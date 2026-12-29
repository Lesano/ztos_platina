#!/bin/bash
# GSI + device layer -> root filesystem image. Run by build.sh inside nsrun.py.
# Needs: BASE (this repo), GSI, PMOS (collected files), QEMU, WORK, IMG,
# ZTOS_USER, and the password on standard input.
set -euo pipefail
IFS= read -r PASSWORD
# Inside the namespace, uid 0 is not the real root
[ "$(id -u)" = 0 ] && [ "$(awk 'NR==1{print $2}' /proc/self/uid_map)" != 0 ] ||
	{ echo "Run it through build.sh" >&2; exit 1; }
R=$WORK/root
cpin() { cp -a --no-preserve=ownership "$@"; }

echo "== Unpacking the GSI"
rm -rf "$R"; mkdir -p "$R"
bsdtar -xpf "$GSI" -C "$R"
rm -f "$R/etc/pacman.d/hooks/90-mkinitcpio-install.hook"	# only for the build (gsi.py)

echo "== Kernel modules, firmware, sound"
cpin "$PMOS/root/." "$R/"
cpin "$BASE/device/xiaomi-platina/overlay/." "$R/"
install -Dm644 "$BASE/device/xiaomi-platina/vendor/ztos/manifest.toml" "$R/vendor/ztos/manifest.toml"
KVER=$(ls "$PMOS/root/usr/lib/modules")

echo "== Qualcomm services, account"
install -m755 "$QEMU" "$R/usr/bin/qemu-aarch64-static"
mount --make-rprivate /
mount --bind "$R" "$R"
mount --rbind /dev "$R/dev"
mount -t proc proc "$R/proc"
mount -t tmpfs tmpfs "$R/tmp"
mkdir -p "$BASE/work/pkg-cache" "$R/var/cache/pacman/pkg"
mount --bind "$BASE/work/pkg-cache" "$R/var/cache/pacman/pkg"
cpin "$BASE/ref/qcom" "$R/tmp/qcom"
cp "$BASE/scripts/patch-ztmetro.py" "$R/tmp/"
rm -f "$R/etc/resolv.conf"; cp -L /etc/resolv.conf "$R/etc/resolv.conf"
ch() { chroot "$R" /usr/bin/env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/bin HOME=/root LANG=C.UTF-8 "$@"; }

ch ZTOS_USER="$ZTOS_USER" KVER="$KVER" /bin/bash -euo pipefail /dev/stdin <<'CHROOT'
pacman --disable-sandbox --noconfirm -Sy --needed bluez bluez-utils meson ninja
cd /tmp/qcom
meson setup qrtr/b qrtr --prefix=/usr --libdir=lib --buildtype=release
ninja -C qrtr/b install
ldconfig
# touch: otherwise make may want qmic to generate these again
touch rmtfs/qmi_rmtfs.[ch] pd-mapper/servreg_loc.[ch]
for d in rmtfs pd-mapper; do
	make -C $d -j"$(nproc)" prefix=/usr
	make -C $d prefix=/usr install
done
make -C diag -j"$(nproc)" diag-router
install -Dm755 diag/diag-router /usr/bin/diag-router
meson setup tqftpserv/b tqftpserv --prefix=/usr --libdir=lib --buildtype=release
ninja -C tqftpserv/b install

# The modem's own data (IMEI, calibration) must never be written: -r
unit=$(find /usr/lib/systemd/system /etc/systemd/system -name rmtfs.service | head -1)
grep -q '^ExecStart=.*rmtfs .*-r' "$unit" || { echo "rmtfs is not read only" >&2; exit 1; }

python3 /tmp/patch-ztmetro.py /usr/src/ztmetro
# Only the two programs that the patch changes: compiling is slow under qemu
make -C /usr/src/ztmetro -j"$(nproc)" settings/ztsettings phone/ztphone
install -m755 /usr/src/ztmetro/phone/ztphone /usr/local/bin/ztphone
install -m755 /usr/src/ztmetro/settings/ztsettings /usr/local/bin/ztsettings
make -C /usr/src/ztmetro clean >/dev/null 2>&1 || true

echo ztos-platina > /etc/hostname
if id alarm >/dev/null 2>&1; then userdel -r alarm >/dev/null 2>&1 || userdel alarm; fi
useradd -m -u 1000 -G wheel,video,audio,input -s /bin/bash "$ZTOS_USER"
passwd -l root >/dev/null
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/10-wheel
chmod 440 /etc/sudoers.d/10-wheel
mkdir -p /etc/ztos
cat > /etc/ztos/user.conf <<CONF
ZTOS_USER=$ZTOS_USER
ZTOS_UID=1000
ZTOS_GID=$(id -g "$ZTOS_USER")
ZTOS_HOME=/home/$ZTOS_USER
CONF
/usr/local/sbin/ztos-user-dropins >/dev/null
depmod -a "$KVER"
for u in greetd NetworkManager systemd-networkd sshd bluetooth rmtfs tqftpserv pd-mapper diag-router \
	platina-bt-mac zboot-usb-gadget zrnperfd ztos-iald msm-firmware-loader serial-getty@ttyGS0; do
	systemctl enable "$u" >/dev/null 2>&1 || { echo "Could not enable $u" >&2; exit 1; }
done
# Galaxy S9 modem, and updates that would bring files for another phone
systemctl mask ztoscorenetworking-modem.service >/dev/null 2>&1 || true
systemctl disable ztos-update-check.timer >/dev/null 2>&1 || true
ztos-ial check --root /
CHROOT
printf '%s:%s\n' "$ZTOS_USER" "$PASSWORD" | ch chpasswd
# The phone's clock may start before this date, and sudo would then refuse
ch chage -d 1 "$ZTOS_USER"

rm -f "$R/etc/resolv.conf" "$R/usr/bin/qemu-aarch64-static"
ln -s /run/systemd/resolve/stub-resolv.conf "$R/etc/resolv.conf"
: > "$R/etc/machine-id"
# One lazy unmount takes everything under it. Unmounting /dev by itself fails:
# its inner mounts belong to the outer namespace.
umount -l "$R"
[ -z "$(ls -A "$R/proc" "$R/tmp" | grep -v ':$' | tr -d '\n')" ] || { echo "$R is still mounted" >&2; exit 1; }

echo "== Image"
MB=$(( $(du -sm "$R" | cut -f1) * 12 / 10 + 512 ))
rm -f "$IMG"
# The label is how the initramfs finds it; it also grows it to the whole partition
/usr/sbin/mke2fs -q -t ext4 -L pmOS_root -m 1 -d "$R" -E root_owner=0:0 "$IMG" "${MB}M"
/usr/sbin/e2fsck -fn "$IMG"
rm -rf "$R"

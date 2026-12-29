#!/bin/bash
# Builds ztOS for the Xiaomi Mi 8 Lite on top of the kernel packages that
# ~/pmos_platina/scripts/build.sh made. Writes nothing to the phone.
#   scripts/build.sh           everything (the GSI is kept: later runs are short)
#   scripts/build.sh boot      only the boot image
#   scripts/build.sh gsi       only the GSI (no questions)
# Variables: PMOS_DIR, OUT, ZTOS_USER, and PMOS_BOOT: the postmarketOS boot image to
# take the initramfs from (default: the first one found with the same kernel)
set -euo pipefail
BASE=$(cd "$(dirname "$0")/.." && pwd); export BASE
PMOS_DIR=${PMOS_DIR:-$HOME/platinapmos}
OUT=${OUT:-$BASE/out}
export WORK=$BASE/work PMOS=$BASE/work/pmos QEMU=$BASE/work/qemu/usr/bin/qemu-aarch64 IMG=$BASE/work/root.img
say() { printf '\n\033[1;32m== %s\033[0m\n' "$*"; }
die() { printf '\033[1;31m%s\033[0m\n' "$*" >&2; exit 1; }
case ${1:-} in ""|boot|gsi) ;; *) sed -n 4,6p "$0"; exit 1;; esac
[ "$(id -u)" != 0 ] || die "Run it as your normal user, without sudo."
for t in newuidmap bsdtar zstd img2simg; do
	command -v $t >/dev/null || die "Missing $t. Run first: scripts/setup-host.sh"
done
[ "${1:-}" = boot ] || [ -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ] || die "ARM programs do not run here. Run: scripts/setup-host.sh"
if [ -z "${1:-}" ]; then
	[ -n "${ZTOS_USER:-}" ] || read -rp "User name for the phone: " ZTOS_USER
	[[ $ZTOS_USER =~ ^[a-z][a-z0-9_-]{0,30}$ ]] || die "Invalid user name"
	if [ -z "${ZTOS_PASS:-}" ]; then
		read -rsp "Password: " ZTOS_PASS; echo; read -rsp "Again: " again; echo
		[ "$ZTOS_PASS" = "$again" ] || die "The passwords are different"
	fi
	[ -n "$ZTOS_PASS" ] || die "Empty password"
fi
mkdir -p "$WORK" "$OUT"

"$BASE/scripts/get-sources.sh"

say "Files from the postmarketOS build"
newest() { ls "$PMOS_DIR"/work/packages/edge/aarch64/$1-[0-9]*.apk 2>/dev/null | sort -V | tail -1; }
CHROOT=$PMOS_DIR/work/chroot_rootfs_xiaomi-platina
rm -rf "$PMOS"; mkdir -p "$PMOS"/{apk,root/usr/{lib/firmware,bin,share/alsa}} "$WORK/qemu"
for p in linux-postmarketos-qcom-sdm660 firmware-xiaomi-platina platina-tweaks; do
	f=$(newest $p); [ -n "$f" ] || die "Package missing: $p. Run ~/pmos_platina/scripts/build.sh"
	echo "${f##*/}"; tar -xzf "$f" -C "$PMOS/apk" 2>/dev/null
done
cp -r "$CHROOT"/usr/lib/firmware/. "$PMOS/root/usr/lib/firmware/"
cp -r "$PMOS"/apk/usr/lib/firmware/. "$PMOS/root/usr/lib/firmware/"
cp -r "$PMOS/apk/usr/lib/modules" "$PMOS/root/usr/lib/"
cp -r "$CHROOT/usr/share/alsa/ucm2" "$PMOS/root/usr/share/alsa/"
cp -r "$PMOS/apk/usr/share/alsa/ucm2/." "$PMOS/root/usr/share/alsa/ucm2/"
cp -r "$PMOS/apk/usr/share/wireplumber" "$PMOS/root/usr/share/"
cp "$CHROOT/usr/sbin/msm-firmware-loader.sh" "$PMOS/root/usr/bin/"	# on Arch, sbin is a link to bin
[ -x "$QEMU" ] || tar -xzf "$(ls "$PMOS_DIR"/work/cache_apk_x86_64/qemu-aarch64-*.apk | tail -1)" -C "$WORK/qemu" 2>/dev/null
[ -x "$QEMU" ] || die "qemu-aarch64 not found in the pmbootstrap cache"

if [ "${1:-}" != gsi ]; then
	say "Boot image"
	made=
	for img in ${PMOS_BOOT:+"$PMOS_BOOT"} "$CHROOT/boot/boot.img" $(ls -t /mnt/c/platform-tools/pmos-*.img 2>/dev/null); do
		[ -f "$img" ] && [ "$(stat -c %s "$img")" -le 67108864 ] || continue
		if python3 "$BASE/scripts/mkboot.py" "$img" "$PMOS/apk/boot/vmlinuz" \
			"$PMOS/apk/boot/dtbs/qcom/sdm660-xiaomi-platina.dtb" "$OUT/ztos-platina-boot.img"; then
			echo "Initramfs from $img"; made=1; break
		fi
	done
	[ -n "$made" ] || die "No postmarketOS boot image with this kernel. Say where it is with PMOS_BOOT."
	[ "${1:-}" != boot ] || exit 0
fi

say "ztOS system (the long part, only the first time)"
# Already packed: skip the builder, which would download Arch Linux ARM again
if ! ls "$BASE"/ref/ztOS/build/ztos/gsi/ztos-gsi-*-aarch64.tar.zst >/dev/null 2>&1; then
	PYTHONPATH=$(ls -d "$PMOS_DIR"/venv/lib/python3*/site-packages) ZTOS_TZ=$(cat /etc/timezone) \
		python3 "$BASE/scripts/nsrun.py" python3 "$BASE/scripts/gsi.py" "$BASE/ref/ztOS" "$QEMU"
fi
GSI=$(ls "$BASE"/ref/ztOS/build/ztos/gsi/ztos-gsi-*-aarch64.tar.zst | tail -1); export GSI
[ "${1:-}" != gsi ] || exit 0

say "Phone system"
export ZTOS_USER
printf '%s\n' "$ZTOS_PASS" | python3 "$BASE/scripts/nsrun.py" unshare --mount --pid --fork bash "$BASE/scripts/assemble.sh"
img2simg "$IMG" "$OUT/ztos-platina-root.img"
rm -f "$IMG"
(cd "$OUT" && sha256sum ztos-platina-*.img > SHA256SUMS)
say "Ready"
ls -lh "$OUT"

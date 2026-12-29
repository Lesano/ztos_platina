# ztOS on the Xiaomi Mi 8 Lite (platina)

**English** | [Português](README.pt.md)

Device layer and build scripts to run [ztOS](https://github.com/Zerone-Laboratories/ztOS) (the ztMETRO shell on Arch Linux ARM) on the Xiaomi Mi 8 Lite (`xiaomi-platina`, Snapdragon 660). The kernel, firmware and initramfs come from the postmarketOS port in [pmos_platina](https://github.com/Lesano/pmos_platina).

> Unofficial, in development, and tested on a single phone. Installing it **erases the phone's data**. There are no images to download: they would contain proprietary firmware, so you build them with the firmware of your own phone.

## Status

Tested on the phone in December 2026, with ztOS 0.2.3-BETA-1.3 and kernel 7.2.15:

| Feature | Status |
|---|---|
| Startup, screen and touch | ✅ |
| Wi-Fi | ✅ |
| Sound | ✅ |
| Battery and percentage | ✅ |
| Brightness | ✅ |
| Vibration | ✅ |
| Bluetooth | 🟡 Turns on, pairing not tested |
| Sensors | 🟡 Not tested |
| Calls, SMS and mobile data | 🟡 Not tested |
| Cameras | ❌ |
| Waydroid | ❌ |
| Suspend | ❌ Off on purpose |

Known limits:
- **Waydroid** does not work: the kernel has no Binder. ztOS also has ATL for Android apps, not tested here.
- **Rear camera**: it works experimentally in pmos_platina, but its libcamera patch is not included here.
- `rmtfs` only reads the modem partitions (`-r`), to protect the IMEI and the calibration. Keep it that way.

## Build

You need an unlocked bootloader and Ubuntu 22.04 (WSL works).

1. Build postmarketOS with [pmos_platina](https://github.com/Lesano/pmos_platina) (`scripts/get-firmware.sh`, then `scripts/build.sh`). Its files are taken from `~/platinapmos` (change it with `PMOS_DIR`).
2. Install the tools. This is the only step that uses sudo; repeat it if WSL restarts:

   ```
   scripts/setup-host.sh
   ```
3. Build ztOS. It asks for the user name and password of the phone:

   ```
   scripts/build.sh
   ```

The first build took about an hour and a half on a laptop with 8 cores, because the ARM programs run in an emulator. The ztOS system is kept, so later builds only repeat the phone part. `scripts/status.sh`, in another terminal, shows the progress (in Portuguese).

The images are left in `out/`. **Do not publish them.**

## Install

**This erases postmarketOS or Android and all the data.** With the phone in fastboot:

```
fastboot flash userdata ztos-platina-root.img
fastboot boot ztos-platina-boot.img
```

The `boot` partition is not changed, so the phone needs the second command at every start. Over USB: `ssh <user>@172.16.42.1`.

## Contents

- `device/xiaomi-platina/`: ztOSIAL manifest and the phone's own files
- `scripts/build.sh`: builds everything, or only `boot` or `gsi`
- `scripts/get-sources.sh`: downloads ztOS and the Qualcomm services at the tested commits
- `scripts/gsi.py`: runs the ztOS builder on Ubuntu 22.04 without changing its code
- `scripts/nsrun.py`: root inside a user namespace, so the build does not need sudo
- `scripts/assemble.sh`: joins the system, kernel modules, firmware and Qualcomm services
- `scripts/patch-ztmetro.py`: vibration, and the hardware names in Settings
- `scripts/mkboot.py`: the boot image. It refuses an initramfs from another kernel build

## Credits

- [Zerone-Laboratories](https://github.com/Zerone-Laboratories/ztOS): ztOS
- [aLpHa-Git-69/ztos-xiaomi-lavender](https://github.com/aLpHa-Git-69/ztos-xiaomi-lavender): the Redmi Note 7 port, which this one follows
- [postmarketOS](https://postmarketos.org) and [sdm660-mainline](https://github.com/sdm660-mainline/linux): initramfs, firmware loader and kernel
- [linux-msm](https://github.com/linux-msm): qrtr, rmtfs, tqftpserv, pd-mapper and diag

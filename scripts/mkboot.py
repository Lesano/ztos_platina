#!/usr/bin/env python3
"""Make the ztOS boot image: kernel + device tree from the postmarketOS kernel
package, and the initramfs of a postmarketOS boot image of the same kernel.
Usage: mkboot.py <pmos boot.img> <vmlinuz> <dtb> <out.img>"""
import hashlib, struct, sys

PAGE = 4096
# No pmos_root_uuid: the initramfs then looks for the label pmOS_root.
# No "splash": nothing in ztOS would stop plymouth, and it would keep the screen.
CMDLINE = (b"clk_ignore_unused pd_ignore_unused regulator_ignore_unused "
           b"consoleblank=0 vt.global_cursor_default=0")

img, vmlinuz, dtb = (open(p, "rb").read() for p in sys.argv[1:4])
assert img[:8] == b"ANDROID!", "not an Android boot image"
ksize, _, rsize, _, second, _, _, page, version = struct.unpack("<9I", img[8:44])
assert (page, second, version) == (PAGE, 0, 0), "unexpected boot image layout"
pad = lambda b: b + b"\0" * (-len(b) % PAGE)
kernel = vmlinuz + dtb
# The modules inside the initramfs only load in the kernel they were built with,
# and all builds have the same version name, so compare the kernel itself.
if img[PAGE:PAGE + len(vmlinuz)] != vmlinuz:
    sys.exit(f"{sys.argv[1]} has another kernel build than the package: its initramfs does not fit")
start = PAGE + len(pad(b"\0" * ksize))
ramdisk = img[start:start + rsize]
assert len(ramdisk) == rsize and len(CMDLINE) < 512
sha = hashlib.sha1()
for part in (kernel, ramdisk, b""):
    sha.update(part + struct.pack("<I", len(part)))
header = b"ANDROID!" + struct.pack("<10I", len(kernel), 0x8000, len(ramdisk), 0x1000000, 0, 0xF00000,
                                   0x100, PAGE, 0, 0)
header += b"\0" * 16 + CMDLINE.ljust(512, b"\0") + sha.digest().ljust(32, b"\0") + b"\0" * 1024
out = pad(header) + pad(kernel) + pad(ramdisk)
assert len(out) <= 67108864, "larger than the boot partition"
open(sys.argv[4], "wb").write(out)
print(f"{sys.argv[4]}: {len(out) >> 20} MiB")

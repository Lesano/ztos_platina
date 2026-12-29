#!/usr/bin/env python3
"""Build the ztOS GSI with its own builder, adapted to this computer:
 - Python 3.10 has no tomllib: tomli has the same functions
 - qemu has to be inside the chroot (the binfmt entry has no F flag)
 - sockets left by gpg-agent make bsdtar fail
 - no initramfs for the Arch kernel: the GSI removes that kernel at the end,
   and making it takes many minutes under qemu
Usage: gsi.py <ztOS checkout> <qemu-aarch64>   (inside nsrun.py)"""
import os, sys
try:
    import tomllib
except ImportError:
    import tomli
    sys.modules["tomllib"] = tomli
src, os.environ["PLATINA_QEMU"] = sys.argv[1:3]
sys.path.insert(0, os.path.join(src, "installer"))
from ztos_installer import build, cli

def patch(old, new):
    assert build.STAGE.count(old) == 1, f"the ztOS builder changed: {old!r}"
    build.STAGE = build.STAGE.replace(old, new)

Q = '"$R/usr/bin/qemu-aarch64-static"'
H = '"$R/etc/pacman.d/hooks/90-mkinitcpio-install.hook"'
patch('mount --bind "$R" "$R"\n', f'install -Dm755 "$PLATINA_QEMU" {Q}\nmkdir -p "$R/etc/pacman.d/hooks"\nln -sfn /dev/null {H}\nmount --bind "$R" "$R"\n')
patch('\tbsdtar --zstd -cpf "$GSITAR" -C "$R" .\n',
      f'\trm -f {Q} {H}\n\tfind "$R" -xdev -type s -delete\n\tbsdtar --zstd -cpf "$GSITAR" -C "$R" .\n')
popen = build.subprocess.Popen
def with_qemu(cmd, *a, env=None, **k):     # the builder passes a fixed environment
    if env is not None:
        env = {**env, "PLATINA_QEMU": os.environ["PLATINA_QEMU"]}
    return popen(cmd, *a, env=env, **k)
build.subprocess.Popen = with_qemu
sys.argv = ["ztos", "build", "--target", "gsi", "--arch", "aarch64", "--hostname", "ztos-platina",
            "--timezone", os.environ.get("ZTOS_TZ", "UTC")]
sys.exit(cli.main())

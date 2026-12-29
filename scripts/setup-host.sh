#!/bin/bash
# What the build needs from Ubuntu. The only step that uses sudo.
set -e
sudo apt-get install -y uidmap libarchive-tools zstd android-sdk-libsparse-utils qt6-base-dev-tools dosfstools mtools
B=/proc/sys/fs/binfmt_misc
# Lost when WSL restarts or after "pmbootstrap shutdown"; same entry as pmbootstrap's
[ -e $B/qemu-aarch64 ] || printf '%s' ':qemu-aarch64:M::\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\xb7\x00:\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:/usr/bin/qemu-aarch64-static:OC' | sudo tee $B/register >/dev/null
echo "Host ready."

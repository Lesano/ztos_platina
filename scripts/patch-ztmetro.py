#!/usr/bin/env python3
"""ztMETRO names Galaxy S9 hardware in its settings and looks only for the S9's
vibrator. Based on what aLpHa-Git-69/ztos-xiaomi-lavender found.
A text that is no longer there is only a warning: none of it is needed to boot."""
import sys
from pathlib import Path

root = Path(sys.argv[1])
PATCHES = {
    "settings/ztsettings.c": [
        ("Exynos 9810 (8 cores), %s", "Snapdragon 660 (8 cores), %s"),
        ("Mali-G72 MP18 (%s), 60 FPS", "Adreno 512 (%s), 60 FPS"),
        ("Samsung Exynos 9810 (10nm LPP)", "Qualcomm Snapdragon 660 (14nm LPP)"),
        ("LITTLE Cluster (Cores 0-3, Cortex-A55)", "LITTLE Cluster (Cores 0-3, Kryo 260 Silver)"),
        ("BIG Cluster (Cores 4-7, M3 Cheetah)", "BIG Cluster (Cores 4-7, Kryo 260 Gold)"),
        ("%.0f MHz (350 - 1794 MHz)", "%.0f MHz (633 - 1843 MHz)"),
        ("%.0f MHz (400 - 2704 MHz)", "%.0f MHz (1113 - 2208 MHz)"),
        ("UFS 2.1 Storage", "eMMC 5.1 Storage"),
        ("ARM Mali-G72 MP18 (Bifrost)", "Qualcomm Adreno 512 (Freedreno)"),
        ("%.0f MHz (260, 455, 572 MHz)", "%.0f MHz (160 - 647 MHz)"),
        ("Super AMOLED 1440x2960 @ 60.00 Hz", "IPS LCD 1080x2280 @ 60.00 Hz"),
        # BlueZ 5.88 prints Paired/Connected twice, so devices looked disconnected
        ("sed -n 's/.*Paired: //p')", "sed -n 's/^\\tPaired: //p' | head -n1)"),
        ("sed -n 's/.*Connected: //p')", "sed -n 's/^\\tConnected: //p' | head -n1)"),
    ],
    "core/zrnvibe.h": [
        ('if (!strcmp(name, "zrn-haptic")) {',
         'if (!strcmp(name, "zrn-haptic") || !strcmp(name, "spmi_haptics")) {'),
    ],
}
for name, pairs in PATCHES.items():
    path = root / name
    text = path.read_text()
    for old, new in pairs:
        if old in text:
            text = text.replace(old, new)
        else:
            print(f"WARNING: not found in {name}: {old}")
    path.write_text(text)

#!/usr/bin/env python3
"""Print a stable path for the first infrared (greyscale only) camera, or exit 1."""
import fcntl
import glob
import os
import struct
import sys

VIDIOC_ENUM_FMT = 0xC0405602
IR_FORMATS = {"GREY", "Y8I ", "Y10 ", "Y12 ", "Y16 "}


def formats(path):
    found = set()
    with open(path, "rb", buffering=0) as f:
        for i in range(32):
            buf = bytearray(64)
            struct.pack_into("II", buf, 0, i, 1)
            try:
                fcntl.ioctl(f, VIDIOC_ENUM_FMT, buf)
            except OSError:
                break
            found.add(bytes(buf[44:48]).decode("ascii", "replace"))
    return found


for dev in sorted(glob.glob("/dev/video*")):
    try:
        f = formats(dev)
    except OSError:
        continue
    if f and f <= IR_FORMATS:
        links = [p for p in sorted(glob.glob("/dev/v4l/by-path/*")) if os.path.realpath(p) == dev]
        links.sort(key=lambda p: "usbv" in p)
        print(links[0] if links else dev)
        sys.exit(0)
sys.exit(1)

#!/usr/bin/env python3
"""Find a USB fingerprint sensor and say if Ubuntu supports it.

Prints "supported ID", "unsupported ID" or "unknown ID". Exits 1 if there is no sensor.
The list comes from Ubuntu's own fingerprint library.
"""
import glob
import os
import re
import sys

ROOT = os.environ.get("SYSROOT", "")
LIST = os.environ.get("FPRINT_LIST", "/usr/lib/udev/hwdb.d/60-autosuspend-libfprint-2.hwdb")


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read().strip()
    except OSError:
        return ""


supported, unsupported, target = set(), set(), None
target = supported
for line in read(LIST).splitlines():
    if line.startswith("# Known unsupported"):
        target = unsupported
    m = re.match(r"usb:v([0-9A-F]{4})p([0-9A-F]{4})", line)
    if m:
        target.add(f"{m[1]}:{m[2]}".lower())

found = []
for vendor in glob.glob(f"{ROOT}/sys/bus/usb/devices/*/idVendor"):
    d = os.path.dirname(vendor)
    usb_id = f"{read(vendor)}:{read(d + '/idProduct')}".lower()
    if usb_id in supported:
        found.append((0, "supported", usb_id))
    elif usb_id in unsupported:
        found.append((1, "unsupported", usb_id))
    elif re.search(r"finger", read(d + "/product"), re.I):
        found.append((2, "unknown", usb_id))
if not found:
    sys.exit(1)
print(*min(found)[1:])

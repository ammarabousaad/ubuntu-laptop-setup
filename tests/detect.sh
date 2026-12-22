#!/usr/bin/env bash
# Hardware detection against made-up machines.
set -euo pipefail
cd "$(dirname "$0")/.."
source lib/common.sh
source lib/detect.sh
SYSROOT="$(mktemp -d)"
trap 'rm -rf "$SYSROOT"' EXIT
mkdir -p "$SYSROOT/sys/class/dmi/id"
bad=0
t() { # t EXPECTED VENDOR FAMILY VERSION NAME
  printf '%s\n' "$2" >"$SYSROOT/sys/class/dmi/id/sys_vendor"
  printf '%s\n' "$3" >"$SYSROOT/sys/class/dmi/id/product_family"
  printf '%s\n' "$4" >"$SYSROOT/sys/class/dmi/id/product_version"
  printf '%s\n' "$5" >"$SYSROOT/sys/class/dmi/id/product_name"
  local got; got="$(detect_brand)"
  if [[ "$got" == "$1" ]]; then echo "ok   $1"; else echo "FAIL expected $1, got $got ($2 / $3)"; bad=1; fi
}
t asus-gaming "ASUSTeK COMPUTER INC." "ASUS TUF Gaming A16" 1.0 "ASUS TUF Gaming A16 FA608UM"
t asus-gaming "ASUSTeK COMPUTER INC." "ROG Zephyrus G14" 1.0 GA403
t asus "ASUSTeK COMPUTER INC." "ASUS Zenbook 14" 1.0 UX3405
t legion LENOVO "Legion 5 16IRX9" "Legion 5 16IRX9" 83DG
t legion-go LENOVO "Legion Go 8APU1" "Legion Go 8APU1" 83E1
t thinkpad LENOVO "ThinkPad T14 Gen 5" "ThinkPad T14 Gen 5" 21ML
t lenovo LENOVO "IdeaPad Slim 5" "IdeaPad Slim 5" 82XE
t msi "Micro-Star International Co., Ltd." Katana 1.0 "Katana 15"
t dell "Dell Inc." XPS "" "XPS 15 9530"
t dell Alienware Alienware "" "Alienware m16"
t hp HP "OMEN by HP" "" "OMEN 16"
t acer-gaming Acer "Acer Nitro 5" V1.1 "Nitro AN515-58"
t acer-gaming Acer "Predator Helios" 1 "Predator PH16-72"
t acer Acer "Swift Go" 1 "Swift SFG14-72"
t razer Razer Blade 1 "Blade 15"
t framework Framework Laptop A1 "Laptop 13"
t tuxedo TUXEDO "" "" InfinityBook
t samsung "SAMSUNG ELECTRONICS CO., LTD." Galaxy "" Book4
t lg "LG Electronics" gram "" 16Z90
t other "Some New Brand" "" "" X1

[[ -z "$(battery_limit_files)" ]] || { echo "FAIL battery limit found on an empty machine"; bad=1; }
mkdir -p "$SYSROOT/sys/class/power_supply/BAT0"; touch "$SYSROOT/sys/class/power_supply/BAT0/charge_control_end_threshold"
[[ -n "$(battery_limit_files)" ]] || { echo "FAIL battery limit not found"; bad=1; }

# Which parts are offered on which machine?
part() { # part NAME STATE
  local got; got="$(SYSROOT="$SYSROOT" FPRINT_LIST=tests/fprint-sample.hwdb ./setup.sh --list | awk -v p="$1" '$1==p {print $2}')"
  if [[ "$got" == "$2" ]]; then echo "ok   $1: $2 ($LABEL)"; else echo "FAIL $1: expected $2, got $got ($LABEL)"; bad=1; fi
}
usb() { mkdir -p "$SYSROOT/sys/bus/usb/devices/1-1"; echo "$1" >"$SYSROOT/sys/bus/usb/devices/1-1/idVendor"; echo "$2" >"$SYSROOT/sys/bus/usb/devices/1-1/idProduct"; echo "$3" >"$SYSROOT/sys/bus/usb/devices/1-1/product"; }
# shellcheck disable=SC1091
if [[ "$(. /etc/os-release && echo "$VERSION_ID")" == 26.04 ]]; then
  LABEL="Nitro AN515-58"; t acer-gaming Acer "Acer Nitro 5" 1 "Nitro AN515-58"; part acer available; part asus not; part fingerprint not
  LABEL="Nitro not in driver"; t acer-gaming Acer "Acer Nitro 5" 1 "Nitro AN515-99"; part acer not
  LABEL="Legion with sensor"; t legion LENOVO "Legion S7" "Legion S7 15ACH6" 82K8; usb 04f3 0c4b "ELAN:Fingerprint"; part legion available; part fingerprint available; part acer not
  fp() { local got; got="$(SYSROOT="$SYSROOT" FPRINT_LIST=tests/fprint-sample.hwdb lib/fingerprint.py || echo none)"; if [[ "$got" == "$1" ]]; then echo "ok   sensor $1"; else echo "FAIL sensor: expected $1, got $got"; bad=1; fi; }
  fp "supported 04f3:0c4b"
  usb 27c6 55a4 Goodix; fp "unsupported 27c6:55a4"
  usb 1234 5678 "Fingerprint Reader"; fp "unknown 1234:5678"
  usb 1234 5678 "Mouse"; fp none
fi
exit "$bad"

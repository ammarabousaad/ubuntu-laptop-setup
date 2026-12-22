# shellcheck shell=bash
# Hardware detection. SYSROOT lets the tests use fake machines.

SYSROOT="${SYSROOT:-}"

dmi() { cat "$SYSROOT/sys/class/dmi/id/$1" 2>/dev/null || true; }

detect_brand() { # prints one short brand id
  local v f
  v="$(dmi sys_vendor)"; f="$(dmi product_family) $(dmi product_version) $(dmi product_name)"
  case "${v,,}" in
    asus*)
      if [[ "$f" =~ (TUF|ROG|Zephyrus|Strix) ]]; then echo asus-gaming; else echo asus; fi ;;
    lenovo*)
      case "${f,,}" in
        *legion\ go*) echo legion-go ;;
        *legion*)   echo legion ;;
        *thinkpad*) echo thinkpad ;;
        *)          echo lenovo ;;
      esac ;;
    micro-star*|msi*)     echo msi ;;
    dell*|alienware*)     echo dell ;;
    hp*|hewlett*)         echo hp ;;
    acer*)
      if [[ "$f" =~ (Nitro|Predator) ]]; then echo acer-gaming; else echo acer; fi ;;
    razer*)               echo razer ;;
    framework*)           echo framework ;;
    system76*)            echo system76 ;;
    tuxedo*)              echo tuxedo ;;
    samsung*)             echo samsung ;;
    lg\ *|lg)             echo lg ;;
    *)                    echo other ;;
  esac
}

is_laptop() { compgen -G "$SYSROOT/sys/class/power_supply/BAT*" >/dev/null; }

battery_limit_files() {
  compgen -G "$SYSROOT/sys/class/power_supply/BAT*/charge_control_end_threshold" || true
}

secure_boot_on() {
  have mokutil && mokutil --sb-state 2>/dev/null | grep -qi 'SecureBoot enabled'
}

# Largest real swap partition: "DEVICE BYTES". Skips swap files and compressed memory.
swap_partition() {
  swapon --show=NAME,TYPE,SIZE --raw --bytes --noheadings 2>/dev/null |
    awk '$2=="partition" && $1 !~ /zram/ && $3>b {b=$3; d=$1} END{if (d) print d, b}'
}

ram_bytes() { awk '/^MemTotal/{printf "%.0f", $2*1024}' /proc/meminfo; }

nvidia_present() {
  local d
  for d in "$SYSROOT"/sys/bus/pci/devices/*; do
    [[ "$(cat "$d/vendor" 2>/dev/null)" == 0x10de && "$(cat "$d/class" 2>/dev/null)" == 0x03* ]] && return 0
  done
  return 1
}

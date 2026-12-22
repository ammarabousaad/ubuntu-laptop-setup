# shellcheck shell=bash disable=SC2034
MOD_DESC="Any brand: firmware updates, battery limit, brand advice"
UNIT=/etc/systemd/system/battery-charge-limit.service

supported() { true; }
check() {
  pkg_installed fwupd || return 1
  [[ -z "$BATTERY_LIMIT" || "$BRAND" == asus-gaming || -z "$(battery_limit_files)" || -f "$UNIT" ]]
}

module_install() {
  apt_install fwupd
  if [[ -n "$BATTERY_LIMIT" && "$BRAND" != asus-gaming && ! -d /sys/module/linuwu_sense ]]; then battery_limit; fi
  if nvidia_present && ! have nvidia-smi; then
    manual "NVIDIA graphics found without its driver. Install it with: sudo ubuntu-drivers install"
  fi
  brand_advice
  manual "Check for firmware updates: fwupdmgr refresh && fwupdmgr get-updates"
}

battery_limit() {
  if ! [[ "$BATTERY_LIMIT" =~ ^[0-9]+$ ]] || (( BATTERY_LIMIT < 50 || BATTERY_LIMIT > 100 )); then fail "BATTERY_LIMIT must be 50 to 100"; fi
  if [[ -z "$(battery_limit_files)" ]]; then warn "This laptop does not offer a battery limit to Linux. Check the BIOS."; return 0; fi
  if systemctl is-active --quiet tlp 2>/dev/null; then warn "TLP already manages the battery, leaving it alone"; return 0; fi
  put_root_text "$UNIT" 644 <<UNITFILE
[Unit]
Description=Limit battery charging to $BATTERY_LIMIT%

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'for f in /sys/class/power_supply/BAT*/charge_control_end_threshold; do echo $BATTERY_LIMIT > "\$\$f"; done'

[Install]
WantedBy=multi-user.target
UNITFILE
  root systemctl daemon-reload
  root systemctl enable battery-charge-limit.service
  root systemctl restart battery-charge-limit.service || warn "The laptop refused $BATTERY_LIMIT%. Some models accept only certain values."
}

brand_advice() {
  local doc="See docs/hardware.md."
  case "$BRAND" in
    asus-gaming) info "ASUS TUF/ROG: choose the 'asus' part for lights and fans." ;;
    legion)      info "Lenovo Legion: the 'legion' part offers fan control. $doc" ;;
    acer-gaming)
      if in_module acer supported; then info "Acer Nitro/Predator: the 'acer' part adds fans, lights and an 80% battery limit. See docs/acer.md."
      else info "Your Nitro/Predator model is not in the driver we use, so only Ubuntu's own driver is used. $doc"; fi ;;
    msi)         info "MSI: Ubuntu includes the msi-ec driver. MControlCenter adds an app for it. $doc" ;;
    acer|hp)     info "Basic keys and power modes work out of the box. Extra gaming controls need unofficial drivers. $doc" ;;
    framework|system76|tuxedo) info "Your laptop maker offers its own Linux tools. $doc" ;;
    other)       info "Brand not recognised. The general parts still work." ;;
    *)           info "Ubuntu already includes the drivers for this brand. $doc" ;;
  esac
}

module_undo() {
  if [[ -f "$UNIT" ]]; then root systemctl disable battery-charge-limit.service; root rm -f "$UNIT"; root systemctl daemon-reload; fi
}

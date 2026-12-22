# shellcheck shell=bash disable=SC2034
MOD_DESC="Acer Nitro/Predator: fans, power modes, lights, battery limit (UNTESTED here)"
MOD_CONFIRM="This replaces Ubuntu's Acer driver with Linuwu-Sense, an unofficial kernel driver that controls fans and power. We could only test that it builds, not run it on an Acer. If it does not load, Ubuntu's driver is put back."
COMMIT=4483b6c38b9bb963ac9ada9ca476578e0c63cc08   # 2026-10-19
SRC="$DATA_DIR/src/linuwu-sense"

# Models named in the driver at the commit above. Others are refused.
MODELS="AN16-41 AN16-42 AN16-43 AN17-51 AN515-44 AN515-45 AN515-54 AN515-55 AN515-57 AN515-58
AN517-41 AN517-54 ANV15-41 ANV15-51 ANV15-52 ANV16-41 ANV16-71 ANV16S-41
PH16-72 PH18-71 PH18-73 PH315-52 PH315-53 PH315-54 PHIN16-71 PHIN16S-71 PHN14-51 PHN16-71 PHN16-72
PHN16-73 PHN16S-71 PTX17-71"

model() { dmi product_name | awk '{print $NF}'; }
supported() { [[ "$BRAND" == acer-gaming ]] && contains "$(model)" "$MODELS"; }
loaded() { compgen -G '/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/*_sense' >/dev/null; }
check() { loaded; }

module_install() {
  local limiter
  if loaded; then ok "The Acer driver is already running"; else
    if secure_boot_on; then fail "Secure Boot is on, so Ubuntu would refuse this driver. Nothing was changed."; fi
    apt_install git build-essential dkms "linux-headers-$(uname -r)" python3-gi gir1.2-gtk-3.0
    clone_at https://github.com/0x7375646F/Linuwu-Sense.git "$COMMIT" "$SRC"
    if (( DRY_RUN )); then info "would build the driver, then replace Ubuntu's Acer driver with it"; return 0; fi

    # Build before touching the running driver: the project's installer removes that one first.
    info "Building the driver..."
    make -C "$SRC" all >"$STATE_DIR/acer-build.log" 2>&1 ||
      fail "The driver does not build on this kernel. Nothing was changed. See $STATE_DIR/acer-build.log"
    make -C "$SRC" clean >/dev/null 2>&1 || true
    # shellcheck disable=SC2024  # the log belongs to the user on purpose
    if ! sudo make -C "$SRC" install >>"$STATE_DIR/acer-build.log" 2>&1 || ! loaded; then
      warn "The driver did not start. Putting Ubuntu's Acer driver back."
      # shellcheck disable=SC2024
      sudo make -C "$SRC" uninstall >>"$STATE_DIR/acer-build.log" 2>&1 || true
      fail "Acer driver not installed. See $STATE_DIR/acer-build.log"
    fi
    manual "Log out and back in, then open 'Penguin Sense' for fans, power modes and lights."
    manual "Watch temperatures during the first game or heavy work. To go back: ./setup.sh --undo acer"
  fi
  if [[ -n "$BATTERY_LIMIT" ]]; then
    for limiter in /sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/*_sense/battery_limiter; do
      if [[ -e "$limiter" ]]; then echo 1 | root tee "$limiter" >/dev/null; info "Charging now stops at 80%, the only limit Acer offers."; fi
    done
  fi
}

module_undo() {
  if [[ ! -d "$SRC" ]]; then fail "Source folder not found: $SRC"; fi
  root make -C "$SRC" uninstall
}

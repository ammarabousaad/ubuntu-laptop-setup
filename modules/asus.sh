# shellcheck shell=bash disable=SC2034
MOD_DESC="ASUS TUF/ROG: keyboard lights, fans, battery limit (asusctl)"
COMMIT=ec09e7629da3e4081d9c342e7f323e30158cccfd   # 6.5.0
SRC="$DATA_DIR/src/asusctl"

supported() { [[ "$BRAND" == asus-gaming ]]; }
LIGHT="$ROOT/config/asus/keyboard-light-wake"
LIGHT_UNIT=/etc/systemd/system/keyboard-light-wake.service

asusctl_ready() { have asusctl && systemctl is-active --quiet asusd; }
needs_light_fix() { "$LIGHT" --find; }
check() { asusctl_ready && { ! needs_light_fix || [[ -f "$LIGHT_UNIT" ]]; }; }

# Some keyboards stay dark after sleep or a full shutdown.
keyboard_light() {
  if ! needs_light_fix; then return 0; fi
  put_root "$LIGHT" /usr/local/sbin/keyboard-light-wake 755
  put_root "$LIGHT.service" "$LIGHT_UNIT"
  root systemctl daemon-reload
  root systemctl enable keyboard-light-wake.service
  root systemctl restart keyboard-light-wake.service
  ok "The keyboard light is now woken at every start and after sleep"
}

module_install() {
  local before board
  if asusctl_ready; then ok "asusctl is already running"; else
    # Built from source: there is no Ubuntu package. Tested on FA608UM.
    apt_install git build-essential cmake pkg-config cargo rustc clang libclang-dev libudev-dev \
      libfontconfig-dev libfreetype-dev libexpat1-dev libxkbcommon-dev libseat-dev libinput-dev \
      libgbm-dev libssl-dev libasound2-dev gettext
    clone_at https://github.com/OpenGamingCollective/asusctl.git "$COMMIT" "$SRC"
    if (( DRY_RUN )); then info "would build and install asusctl (about 5 to 10 minutes)"; keyboard_light; return 0; fi
    board="$(dmi board_name)"
    python3 "$ROOT/lib/asus-board.py" "$SRC/rog-aura/data/aura_support.ron" "$board"
    info "Building asusctl. This takes a while..."
    (cd "$SRC" && nice cargo build --release --locked -j "$(( ($(nproc) + 1) / 2 ))") >"$STATE_DIR/asusctl-build.log" 2>&1 ||
      fail "Build failed. See $STATE_DIR/asusctl-build.log"
    before="$(powerprofilesctl get 2>/dev/null || true)"
    sudo make -C "$SRC" install >/dev/null
    sudo systemctl daemon-reload
    sudo systemctl reload dbus
    sudo udevadm control --reload
    sudo systemctl start asusd
    sleep 3
    # Ubuntu's own menu stays in charge of power modes; two managers would conflict.
    sudo systemctl stop asusd
    sudo sed -i -E 's/^(\s*(change_platform_profile_on_ac|change_platform_profile_on_battery|platform_profile_linked_epp):\s*)true/\1false/' /etc/asusd/asusd.ron
    sudo systemctl start asusd
    if [[ -n "$before" ]]; then powerprofilesctl set "$before"; fi
  fi
  keyboard_light
  if [[ -n "$BATTERY_LIMIT" ]]; then run asusctl battery limit "$BATTERY_LIMIT"; fi
}

module_undo() {
  if [[ -f "$LIGHT_UNIT" ]]; then
    root systemctl disable keyboard-light-wake.service
    root rm -f "$LIGHT_UNIT" /usr/local/sbin/keyboard-light-wake
  fi
  root systemctl stop asusd
  if [[ -d "$SRC" ]]; then root make -C "$SRC" uninstall; else warn "Source folder not found; run 'make uninstall' where you built it"; fi
  root systemctl daemon-reload
  root udevadm control --reload
}

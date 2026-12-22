# shellcheck shell=bash disable=SC2034
MOD_DESC="Face login with an infrared camera (Howdy)"
MOD_CONFIRM="Face login is less secure than a password: a good printed photo might fool it, and it also unlocks sudo. It is installed switched OFF."
POPUP=/etc/systemd/system/polkit-agent-helper@.service.d/howdy.conf

supported() { python3 "$ROOT/lib/ir-camera.py" >/dev/null 2>&1; }
check() { pkg_installed howdy; }
face_on() { grep -qs pam_howdy /etc/pam.d/common-auth; }

module_install() {
  local cam
  if check; then ok "Howdy is already installed"; return 0; fi
  cam="$(python3 "$ROOT/lib/ir-camera.py")" || fail "No infrared camera found"
  apt_install software-properties-common v4l-utils
  root add-apt-repository -y ppa:boltgolt/howdy
  info "Howdy now builds its face library. This takes a few minutes."
  APT_UPDATED=1 apt_install howdy
  root pam-auth-update --disable howdy
  root sed -i "s|^device_path = .*|device_path = $cam|" /etc/howdy/config.ini
  if (( ! DRY_RUN )) && face_on; then fail "Face login is still on. Run: sudo pam-auth-update --disable howdy"; fi
  manual "Save your face: sudo howdy add   Test it: sudo howdy test"
  manual "When the test works, switch face login on: ./setup.sh --enable-face"
}

enable_face() {
  check || fail "Install it first: ./setup.sh --only face-login"
  sudo test -s "/etc/howdy/models/$USER.dat" || fail "No saved face. Run: sudo howdy add"
  warn "$MOD_CONFIRM"
  warn "Open a second terminal now, run 'sudo -s' in it and keep it open. If login breaks, run there: pam-auth-update --disable howdy"
  confirm "Is the second terminal ready? Switch face login on?" || { info "Nothing changed."; return 0; }
  root pam-auth-update --enable howdy
  ok "On. Test in a new terminal: sudo -k; sudo whoami   Then cover the camera and check that your password still works."
  if confirm "Also allow face unlock in ALL system password windows (1Password, app installs, admin prompts)?"; then
    put_root_text "$POPUP" 644 <<'UNITFILE'
[Service]
PrivateDevices=no
DeviceAllow=char-video4linux rw
UNITFILE
    root systemctl daemon-reload
  fi
}

module_undo() {
  root pam-auth-update --disable howdy
  root rm -f "$POPUP"
  root systemctl daemon-reload
  root apt-get purge -y howdy
  root add-apt-repository -y --remove ppa:boltgolt/howdy
}

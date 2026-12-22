# shellcheck shell=bash disable=SC2034
MOD_DESC="Fingerprint login"

sensor() { SYSROOT="$SYSROOT" python3 "$ROOT/lib/fingerprint.py"; }
supported() { sensor >/dev/null 2>&1; }
enrolled() { have fprintd-list && fprintd-list "$USER" 2>/dev/null | grep -q '#[0-9]'; }
check() { pkg_installed fprintd && pkg_installed libpam-fprintd && enrolled; }

module_install() {
  local state id
  read -r state id < <(sensor) || true
  apt_install fprintd libpam-fprintd
  case "$state" in
    unsupported) fail "Your sensor ($id) has no driver in Ubuntu yet. See docs/fingerprint.md." ;;
    unknown)     warn "Your sensor ($id) is not on Ubuntu's list, so it may not work. See docs/fingerprint.md." ;;
    *)           ok "Your sensor ($id) is supported" ;;
  esac
  if enrolled; then ok "A fingerprint is already saved"; return 0; fi
  manual "Save your fingerprint: Settings > System > Users > Fingerprint Login. It then works on the login and lock screens."
  manual "To also use it for sudo: ./setup.sh --enable-fingerprint"
}

enable_fingerprint() {
  enrolled || fail "No saved fingerprint. Add one first: Settings > System > Users > Fingerprint Login"
  warn "Your fingerprint will also work for sudo and admin windows. Your password keeps working."
  warn "Open a second terminal now, run 'sudo -s' in it and keep it open. If something breaks, run there: pam-auth-update --disable fprintd"
  confirm "Is the second terminal ready? Switch it on?" || { info "Nothing changed."; return 0; }
  root pam-auth-update --enable fprintd
  ok "On. Test in a new terminal: sudo -k; sudo whoami   Then wait 10 seconds without touching the sensor and check your password."
}

module_undo() {
  root pam-auth-update --disable fprintd
  info "Fingerprint is off for sudo. To remove it from the login screen, delete it in Settings > System > Users."
}

# shellcheck shell=bash disable=SC2034
MOD_DESC="Razer: keyboard and mouse lights (OpenRazer, UNTESTED here)"
MOD_CONFIRM="This loads an extra kernel driver. We could not test it."

supported() {
  local d
  [[ "$BRAND" == razer ]] && return 0
  for d in "$SYSROOT"/sys/bus/usb/devices/*/idVendor; do
    [[ "$(cat "$d" 2>/dev/null)" == 1532 ]] && return 0
  done
  return 1
}
check() { pkg_installed openrazer-meta; }
module_install() {
  apt_install openrazer-meta
  root gpasswd -a "$USER" plugdev
  manual "Restart to use OpenRazer. Polychromatic is a good app for it."
}
module_undo() { root apt-get remove -y openrazer-meta; }

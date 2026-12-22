# shellcheck shell=bash disable=SC2034
MOD_DESC="Media: VLC, OBS Studio, GIMP, Flameshot"

supported() { true; }
check() { local a; [[ -n "$MEDIA_APPS" ]] || return 1; for a in $MEDIA_APPS; do pkg_installed "$a" || return 1; done; }
module_install() {
  [[ -n "$MEDIA_APPS" ]] || MEDIA_APPS="vlc obs-studio gimp flameshot"
  # shellcheck disable=SC2086
  apt_install $MEDIA_APPS
}
module_undo() { root apt-get remove -y vlc obs-studio gimp flameshot; }

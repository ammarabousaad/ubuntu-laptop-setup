# shellcheck shell=bash disable=SC2034
MOD_DESC="Lenovo Legion: fan and power driver from Ubuntu (UNTESTED here)"
MOD_CONFIRM="This loads an extra kernel driver that can control fans. We could not test it. Check that your model is listed at github.com/johnfanv2/LenovoLegionLinux first."

supported() { [[ "$BRAND" == legion ]]; }
check() { pkg_installed lenovolegionlinux-dkms; }
module_install() {
  if secure_boot_on; then warn "Secure Boot is on: Ubuntu will ask you to set a password and enrol a key at the next restart."; fi
  apt_install lenovolegionlinux-dkms
  manual "Restart to load the Legion driver."
}
module_undo() { root apt-get remove -y lenovolegionlinux-dkms; }

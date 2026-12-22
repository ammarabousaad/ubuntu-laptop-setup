# shellcheck shell=bash disable=SC2034
MOD_DESC="Faster start: turn off the crash-dump service"
CFG=/etc/default/grub.d/kdump-tools.cfg

supported() { pkg_installed kdump-tools; }
check() { ! systemctl is-enabled --quiet kdump-tools.service 2>/dev/null && [[ ! -f "$CFG" ]]; }
module_install() {
  if check; then ok "Already off"; return 0; fi
  root systemctl disable kdump-tools.service
  if [[ -f "$CFG" ]]; then root mv "$CFG" "$CFG.off"; fi
  root update-grub
}
module_undo() {
  if [[ -f "$CFG.off" ]]; then root mv "$CFG.off" "$CFG"; fi
  root systemctl enable kdump-tools.service
  root update-grub
}

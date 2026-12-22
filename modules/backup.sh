# shellcheck shell=bash disable=SC2034
MOD_DESC="Backups and security: Timeshift, Deja Dup, firewall"

supported() { true; }
check() {
  local t
  [[ -n "$BACKUP_TOOLS" ]] || return 1
  for t in $BACKUP_TOOLS; do
    case "$t" in
      firewall) grep -qs '^ENABLED=yes' /etc/ufw/ufw.conf || return 1 ;;
      *) pkg_installed "$t" || return 1 ;;
    esac
  done
}
module_install() {
  [[ -n "$BACKUP_TOOLS" ]] || BACKUP_TOOLS="timeshift deja-dup firewall"
  if contains timeshift "$BACKUP_TOOLS"; then apt_install timeshift; manual "Open Timeshift once and choose where to keep system snapshots."; fi
  if contains deja-dup "$BACKUP_TOOLS"; then apt_install deja-dup; manual "Open Backups (Deja Dup) and choose an external drive or cloud storage."; fi
  if contains firewall "$BACKUP_TOOLS"; then
    apt_install ufw
    # Never lock out someone who is connected over SSH.
    if systemctl is-active --quiet ssh.service ssh.socket 2>/dev/null; then root ufw allow OpenSSH; fi
    root ufw default deny incoming
    root ufw default allow outgoing
    if [[ -d "$HOME/.local/share/gnome-shell/extensions/gsconnect@andyholmes.github.io" ]] || contains gsconnect "$EXTENSIONS"; then
      root ufw allow 1714:1764/tcp comment GSConnect
      root ufw allow 1714:1764/udp comment GSConnect
    fi
    root ufw --force enable
    info "Ports published by Docker bypass this firewall."
  fi
}
module_undo() { root ufw disable; info "Timeshift and Deja Dup were left installed, with your backups."; }

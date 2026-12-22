# shellcheck shell=bash disable=SC2034
MOD_DESC="Hibernation, with protection for Windows drives (EXPERIMENTAL)"
MOD_CONFIRM="Hibernation can fail with some graphics drivers, and unsaved work is then lost. It also writes memory, possibly including passwords, to the swap partition."
CFG=/etc/default/grub.d/91-hibernate.cfg

supported() { grep -qw disk /sys/power/state 2>/dev/null && have dracut && have update-grub; }
check() { grep -qs 'resume=UUID=' /etc/default/grub.d/*.cfg && systemctl is-enabled --quiet unmount-windows.service 2>/dev/null; }

module_install() {
  local dev size ram uuid h="$ROOT/config/hibernate"
  if check; then ok "Hibernation is already set up"; return 0; fi
  if secure_boot_on; then fail "Secure Boot is on, and Linux blocks hibernation with it."; fi
  read -r dev size < <(swap_partition) || true
  [[ -n "${dev:-}" ]] || fail "No swap partition found. Hibernation needs one; swap files are not supported here."
  case "$(readlink -f "$dev")" in /dev/dm-*) fail "Encrypted or LVM swap is not supported here." ;; esac
  ram="$(ram_bytes)"
  if (( size * 10 < ram * 6 )); then
    fail "The swap partition is too small: $(( size / 1000000000 )) GB for $(( ram / 1000000000 )) GB of memory. It needs at least 60%."
  fi
  if (( size < ram )); then warn "Swap is smaller than memory, so hibernation can fail when memory is very full."; fi
  # By UUID: names like nvme0n1 can change between restarts.
  uuid="$(lsblk -no UUID "$dev")"
  [[ -n "$uuid" ]] || fail "Could not read the ID of $dev"

  put_root "$h/90-resume.conf" /etc/dracut.conf.d/90-resume.conf
  put_root "$h/unmount-windows" /usr/local/sbin/unmount-windows 755
  put_root "$h/unmount-windows.service" /etc/systemd/system/unmount-windows.service
  root install -D -m 644 "$h/10-enable-hibernate.rules" /etc/polkit-1/rules.d/10-enable-hibernate.rules
  # shellcheck disable=SC2016
  printf 'GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT resume=UUID=%s"\n' "$uuid" | put_root_text "$CFG" 644
  root systemctl daemon-reload
  root systemctl enable unmount-windows.service
  root update-initramfs -u
  root update-grub
  manual "Restart, then test hibernation with unimportant work open: systemctl hibernate"
  manual "In Windows, turn off Fast Startup before using its drives from Ubuntu."
}

module_undo() {
  root systemctl disable unmount-windows.service
  root rm -f "$CFG" /etc/dracut.conf.d/90-resume.conf /etc/polkit-1/rules.d/10-enable-hibernate.rules \
    /etc/systemd/system/unmount-windows.service /usr/local/sbin/unmount-windows
  root systemctl daemon-reload
  root update-initramfs -u
  root update-grub
}

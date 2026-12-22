# shellcheck shell=bash disable=SC2034
MOD_DESC="Boot menu: clean dark GRUB theme that also lists Windows"
THEME=/boot/grub/themes/ubuntu-laptop-setup
CFG=/etc/default/grub.d/90-ubuntu-laptop-setup.cfg

supported() { have update-grub && [[ -d /boot/grub ]]; }
check() { grep -qs '^GRUB_THEME=' /etc/default/grub.d/*.cfg; }

module_install() {
  local tmp logo=/usr/share/pixmaps/ubuntu-logo.svg font f
  if check && [[ ! -f "$CFG" ]]; then ok "A boot theme is already set by another file, leaving it alone"; return 0; fi
  apt_install os-prober fonts-dejavu-core python3-gi gir1.2-gdkpixbuf-2.0 librsvg2-common
  tmp="$(mktemp -d)"
  cp -R "$ROOT/config/grub/." "$tmp/"
  font="$(fc-match -f '%{file}' 'DejaVu Sans:style=Book' 2>/dev/null || true)"
  if ! grub-mkfont -s 22 -o "$tmp/dejavu22.pf2" "${font:-/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf}" 2>/dev/null; then
    sed -i 's/DejaVu Sans Regular 22/Unifont Regular 16/' "$tmp/theme.txt"
  fi
  # Ubuntu's logo is a trademark, so it is taken from the system and not shipped here.
  if ! python3 - "$logo" "$tmp/logo.png" 2>/dev/null <<'PY'
import sys, gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf
GdkPixbuf.Pixbuf.new_from_file_at_scale(sys.argv[1], 100, 100, True).savev(sys.argv[2], "png", [], [])
PY
  then sed -i '/^# Logo image/,/^}/d' "$tmp/theme.txt"; fi
  root install -d "$THEME/icons"
  for f in "$tmp"/*.*; do root install -m 644 "$f" "$THEME/"; done
  for f in "$tmp"/icons/*; do root install -m 644 "$f" "$THEME/icons/"; done
  rm -rf "$tmp"
  put_root_text "$CFG" 644 <<GRUBCFG
GRUB_TIMEOUT_STYLE=menu
GRUB_TIMEOUT=4
GRUB_RECORDFAIL_TIMEOUT=6
GRUB_DISABLE_OS_PROBER=false
GRUB_GFXMODE=auto
GRUB_THEME=$THEME/theme.txt
GRUBCFG
  root update-grub
  if (( ! DRY_RUN )); then
    sudo grep -q "^menuentry 'Ubuntu" /boot/grub/grub.cfg || fail "Ubuntu is missing from the boot menu. Do NOT restart; run: ./setup.sh --undo boot-menu"
    if compgen -G '/boot/efi/EFI/Microsoft' >/dev/null || lsblk -rno FSTYPE | grep -qx ntfs; then
      sudo grep -qi "^menuentry 'Windows" /boot/grub/grub.cfg || warn "Windows was not found. You can still start it from the firmware menu."
    fi
  fi
}

module_undo() {
  root rm -f "$CFG"
  root rm -rf "$THEME"
  root update-grub
}

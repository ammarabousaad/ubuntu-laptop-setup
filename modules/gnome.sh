# shellcheck shell=bash disable=SC2034
MOD_DESC="Desktop: GNOME extensions, dark theme, shortcuts"
EXT_DIR="$HOME/.local/share/gnome-shell/extensions"
TILING_BUILTIN="tiling-assistant@ubuntu.com"

supported() { have gnome-shell && have gsettings; }

ext_uuid() {
  case "$1" in
    blur) echo blur-my-shell@aunetx ;;
    vitals) echo Vitals@CoreCoding.com ;;
    clipboard) echo copyous@boerdereinar.dev ;;
    caffeine) echo caffeine@patapon.info ;;
    just-perfection) echo just-perfection-desktop@just-perfection ;;
    gsconnect) echo gsconnect@andyholmes.github.io ;;
    tiling) echo tilingshell@ferrarodomenico.com ;;
    hibernate-button) echo hibernate-power-menu@arnakazim ;;
    *) return 1 ;;
  esac
}

check() {
  local e
  for e in $EXTENSIONS; do [[ -d "$EXT_DIR/$(ext_uuid "$e")" ]] || return 1; done
}

install_extension() {
  local uuid="$1" major url tmp
  [[ -d "$EXT_DIR/$uuid" ]] && { ok "Already installed: $uuid"; return 0; }
  major="$(gnome-shell --version | grep -oE '[0-9]+' | head -1)"
  url="$(curl -fsSL --max-time 30 "https://extensions.gnome.org/extension-info/?uuid=$uuid&shell_version=$major" |
    python3 -c 'import json,sys; print(json.load(sys.stdin)["download_url"])' 2>/dev/null)" || true
  if [[ -z "$url" ]]; then warn "$uuid has no version for GNOME $major, skipped"; return 0; fi
  if (( DRY_RUN )); then info "would install extension $uuid"; return 0; fi
  tmp="$(mktemp -d)"
  fetch "https://extensions.gnome.org$url" "$tmp/ext.zip"
  gnome-extensions install --force "$tmp/ext.zip"
  rm -rf "$tmp"
}

module_install() {
  local e uuid pkgs=(curl python3)
  contains vitals "$EXTENSIONS" && pkgs+=(gir1.2-gtop-2.0)
  contains clipboard "$EXTENSIONS" && pkgs+=(gir1.2-gda-5.0 gir1.2-gsound-1.0)
  apt_install "${pkgs[@]}"

  # Private safety copy of all desktop settings. It stays on this computer.
  if [[ ! -f "$STATE_DIR/desktop-before.ini" ]] && (( ! DRY_RUN )); then
    install -d -m 700 "$STATE_DIR"
    (umask 077; dconf dump / >"$STATE_DIR/desktop-before.ini")
  fi

  for e in $EXTENSIONS; do
    uuid="$(ext_uuid "$e")" || { warn "Unknown extension: $e"; continue; }
    install_extension "$uuid"
    (( DRY_RUN )) || [[ -d "$EXT_DIR/$uuid" ]] || continue
    if [[ -f "$ROOT/config/dconf/$e.ini" ]]; then load_settings "$ROOT/config/dconf/$e.ini"; fi
    run python3 "$ROOT/lib/strv.py" org.gnome.shell enabled-extensions add "$uuid"
  done
  if contains tiling "$EXTENSIONS"; then
    run python3 "$ROOT/lib/strv.py" org.gnome.shell disabled-extensions add "$TILING_BUILTIN"
  fi
  if [[ -f "$PROFILE_SETTINGS" ]]; then load_settings "$PROFILE_SETTINGS"; fi
  if [[ -n "$EXTENSIONS" ]]; then manual "Log out and back in to load new GNOME extensions."; fi
}

load_settings() {
  if (( DRY_RUN )); then info "would load settings: $(basename "$1")"; else dconf load / <"$1"; fi
}

module_undo() {
  local f="$STATE_DIR/desktop-before.ini"
  [[ -f "$f" ]] || fail "No saved desktop settings found"
  run dconf reset -f /org/gnome/shell/extensions/
  run dconf reset /org/gnome/shell/enabled-extensions
  run dconf reset /org/gnome/shell/disabled-extensions
  if (( DRY_RUN )); then info "would restore $f"; else dconf load / <"$f"; fi
  info "Settings restored. Log out and back in."
}

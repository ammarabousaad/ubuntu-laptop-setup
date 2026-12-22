# shellcheck shell=bash disable=SC2034
MOD_DESC="Apps: browsers, chat, editors, Docker (you choose)"

supported() { true; }

app_installed() {
  case "$1" in
    ghostty|1password|claude-desktop|code) pkg_installed "$1" ;;
    vscode) pkg_installed code ;;
    chrome) pkg_installed google-chrome-stable ;;
    docker) pkg_installed docker-ce ;;
    telegram) snap_installed telegram-desktop ;;
    claude-code) have claude || [[ -x "$HOME/.local/bin/claude" ]] ;;
    *) snap_installed "$1" ;;
  esac
}

check() { local a; for a in $APPS; do app_installed "$a" || return 1; done; }

# add_repo NAME URL SUITE COMPONENT KEY_URL FINGERPRINT KEY_PATH
# The signing key is only trusted if its fingerprint matches the one written here.
add_repo() {
  local name="$1" url="$2" suite="$3" comp="$4" key_url="$5" want="$6" key="$7" tmp got
  if grep -rqsF "$url" /etc/apt/sources.list.d; then return 0; fi
  if (( DRY_RUN )); then info "would add software source: $url"; return 0; fi
  tmp="$(mktemp -d)"
  fetch "$key_url" "$tmp/key.asc"
  got="$(gpg --homedir "$tmp" --show-keys --with-colons "$tmp/key.asc" 2>/dev/null |
    awk -F: '$1=="pub"{p=1} $1=="fpr"&&p{print $10; p=0}')"
  if [[ "$got" != "$want" ]]; then rm -rf "$tmp"; fail "Signing key for $name changed. Expected $want, got $got"; fi
  if [[ "$key" == *.gpg ]]; then gpg --homedir "$tmp" --dearmor <"$tmp/key.asc" >"$tmp/key"; else cp "$tmp/key.asc" "$tmp/key"; fi
  sudo install -D -m 644 "$tmp/key" "$key"
  printf 'Types: deb\nURIs: %s\nSuites: %s\nComponents: %s\nArchitectures: amd64\nSigned-By: %s\n' \
    "$url" "$suite" "$comp" "$key" | sudo tee "/etc/apt/sources.list.d/$name.sources" >/dev/null
  rm -rf "$tmp"
  APT_UPDATED=0
}

install_app() {
  case "$1" in
    ghostty)
      apt_install ghostty
      put_user "$ROOT/config/ghostty" "$HOME/.config/ghostty/config" ;;
    gradia)
      snap_install gradia
      if have gsettings && [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
        if (( DRY_RUN )); then info "would set Super+Shift+S to Gradia"; else
          dconf load / <"$ROOT/config/dconf/gradia.ini"
          python3 "$ROOT/lib/strv.py" org.gnome.settings-daemon.plugins.media-keys custom-keybindings add \
            /org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/gradia/
        fi
      fi ;;
    1password)
      add_repo 1password https://downloads.1password.com/linux/debian/amd64 stable main \
        https://downloads.1password.com/linux/keys/1password.asc 3FEF9748469ADBE15DA7CA80AC2D62742012EA22 \
        /usr/share/keyrings/1password-archive-keyring.gpg
      apt_install 1password ;;
    chrome)
      add_repo google-chrome https://dl.google.com/linux/chrome-stable/deb/ stable main \
        https://dl.google.com/linux/linux_signing_key.pub EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796 \
        /usr/share/keyrings/google-chrome.gpg
      apt_install google-chrome-stable ;;
    vscode)
      add_repo vscode https://packages.microsoft.com/repos/code stable main \
        https://packages.microsoft.com/keys/microsoft.asc BC528686B50D79E339D3721CEB3E94ADBE1229CF \
        /usr/share/keyrings/microsoft.gpg
      apt_install code ;;
    claude-desktop)
      add_repo claude-desktop https://downloads.claude.ai/claude-desktop/apt/stable stable main \
        https://downloads.claude.ai/claude-desktop/key.asc 31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE \
        /usr/share/keyrings/claude-desktop-archive-keyring.asc
      apt_install claude-desktop ;;
    claude-code)
      if app_installed claude-code; then ok "Already installed: claude-code"; return 0; fi
      if (( DRY_RUN )); then info "would run the official installer from claude.ai"; return 0; fi
      local tmp; tmp="$(mktemp)"
      fetch https://claude.ai/install.sh "$tmp"
      bash "$tmp"
      rm -f "$tmp" ;;
    docker)
      # shellcheck disable=SC1091
      add_repo docker https://download.docker.com/linux/ubuntu "$(. /etc/os-release && echo "$VERSION_CODENAME")" stable \
        https://download.docker.com/linux/ubuntu/gpg 9DC858229FC7DD38854AE2D88D81803C0EBFCD88 \
        /etc/apt/keyrings/docker.asc
      apt_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin ;;
    slack) snap_install slack ;;
    telegram) snap_install telegram-desktop ;;
    nordvpn)
      snap_install nordvpn
      local plug
      for plug in firewall-control hardware-observe login-session-observe network-control network-manager network-observe system-observe; do
        if ! snap connections nordvpn 2>/dev/null | grep -qE "nordvpn:$plug +:"; then root snap connect "nordvpn:$plug"; fi
      done
      if ! id -nG "$USER" | grep -qw nordvpn; then
        getent group nordvpn >/dev/null || root groupadd nordvpn
        root usermod -aG nordvpn "$USER"
        manual "Restart once so NordVPN works, then run: nordvpn login"
      fi ;;
    *) warn "Unknown app: $1" ;;
  esac
}

module_install() {
  local a bad=()
  [[ "$(dpkg --print-architecture)" == amd64 ]] || fail "These apps need a 64-bit Intel or AMD computer"
  apt_install curl gnupg python3
  for a in $APPS; do
    set +e; ( set -e; install_app "$a" ); local rc=$?; set -e
    if (( rc )); then bad+=("$a"); fi
  done
  if (( ${#bad[@]} )); then fail "Not installed: ${bad[*]}"; fi
}

module_undo() { info "Remove apps from the App Center, or with: sudo apt remove NAME / sudo snap remove NAME"; }

# shellcheck shell=bash disable=SC2034
MOD_DESC="Terminal: zsh, Oh My Zsh, Powerlevel10k and chosen plugins"
OMZ="$HOME/.oh-my-zsh"
FONTS="$HOME/.local/share/fonts/MesloLGS-NF"

supported() { true; }

check() {
  have zsh && [[ -d "$OMZ/custom/themes/powerlevel10k" ]] &&
    [[ "$(getent passwd "$USER" | cut -d: -f7)" == */zsh ]] && [[ -f "$HOME/.p10k.zsh" ]] &&
    cmp -s "$ROOT/config/zshrc" "$HOME/.zshrc"
}

install_fonts() {
  local name sum base="https://github.com/romkatv/powerlevel10k-media/raw/master" tmp
  tmp="$(mktemp -d)"
  while read -r sum name; do
    [[ -f "$FONTS/$name" ]] && continue
    if (( DRY_RUN )); then info "would download font: $name"; continue; fi
    fetch "$base/${name// /%20}" "$tmp/$name"
    echo "$sum  $tmp/$name" | sha256sum -c --status || { rm -rf "$tmp"; fail "Font checksum mismatch: $name"; }
    install -D -m 644 "$tmp/$name" "$FONTS/$name"
  done <<'LIST'
d97946186e97f8d7c0139e8983abf40a1d2d086924f2c5dbf1c29bd8f2c6e57d MesloLGS NF Regular.ttf
b6c0199cf7c7483c8343ea020658925e6de0aeb318b89908152fcb4d19226003 MesloLGS NF Bold.ttf
6f357bcbe2597704e157a915625928bca38364a89c22a4ac36e7a116dcd392ef MesloLGS NF Italic.ttf
56b4131adecec052c4b324efb818dd326d586dbc316fc68f98f1cae2eb8d1220 MesloLGS NF Bold Italic.ttf
LIST
  rm -rf "$tmp"
  run fc-cache -f "$FONTS"
}

module_install() {
  local pkgs=(zsh git curl fontconfig) p="$OMZ/custom/plugins"
  contains fzf-tab "$SHELL_PLUGINS" && pkgs+=(fzf)
  contains smart-cd "$SHELL_PLUGINS" && pkgs+=(zoxide fzf)
  contains history "$SHELL_PLUGINS" && pkgs+=(atuin)
  contains modern-tools "$SHELL_PLUGINS" && pkgs+=(eza bat fd-find ripgrep btop)
  apt_install "${pkgs[@]}"

  clone_at https://github.com/ohmyzsh/ohmyzsh.git 0893db3e715cd36b26095739aa6ea546d6cf77fc "$OMZ"
  clone_at https://github.com/romkatv/powerlevel10k.git 00919c410b0b831044202028b0d77caa1a3a2f5a "$OMZ/custom/themes/powerlevel10k"
  if contains autosuggestions "$SHELL_PLUGINS"; then
    clone_at https://github.com/zsh-users/zsh-autosuggestions.git 85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5 "$p/zsh-autosuggestions"
  fi
  if contains syntax-highlighting "$SHELL_PLUGINS"; then
    clone_at https://github.com/zdharma-continuum/fast-syntax-highlighting.git 4672ad5dd9ad68a7effc1476d65afb7c584ce2b3 "$p/fast-syntax-highlighting"
  fi
  if contains fzf-tab "$SHELL_PLUGINS"; then
    clone_at https://github.com/Aloxaf/fzf-tab.git 24105b15714bfec37989ed5c5b6e60f572253019 "$p/fzf-tab"
  fi

  install_fonts
  put_user "$ROOT/config/zshrc" "$HOME/.zshrc"
  if [[ ! -f "$HOME/.p10k.zsh" ]]; then
    run cp "$OMZ/custom/themes/powerlevel10k/config/p10k-rainbow.zsh" "$HOME/.p10k.zsh"
  fi
  if contains history "$SHELL_PLUGINS"; then
    [[ -f "$HOME/.config/atuin/config.toml" ]] || put_user "$ROOT/config/atuin.toml" "$HOME/.config/atuin/config.toml"
  fi
  if [[ "$(getent passwd "$USER" | cut -d: -f7)" != */zsh ]]; then
    root usermod --shell /usr/bin/zsh "$USER"
    manual "Log out and back in so new terminals use zsh."
  fi
}

module_undo() {
  local old
  root usermod --shell /bin/bash "$USER"
  # Only touch .zshrc if it is still the one from this project.
  if ! cmp -s "$ROOT/config/zshrc" "$HOME/.zshrc"; then info "Your .zshrc has its own changes, leaving it alone"
  elif old="$(latest_backup "$HOME/.zshrc")"; then run cp "$old" "$HOME/.zshrc"
  else run rm -f "$HOME/.zshrc"; fi
  info "Oh My Zsh and the tools were left installed. bash is your shell again after the next login."
}

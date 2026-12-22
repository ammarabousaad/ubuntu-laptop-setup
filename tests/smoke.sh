#!/usr/bin/env bash
# Runs the terminal and Node parts in a temporary home, with a fake sudo.
# Needs their Ubuntu packages to be installed already. Changes nothing on the system.
# shellcheck disable=SC2016
set -euo pipefail
cd "$(dirname "$0")/.."
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/home"
printf '#!/bin/sh\necho "$*" >>"%s/sudo.log"\n' "$T" >"$T/bin/sudo"
chmod +x "$T/bin/sudo"
echo '# old file' >"$T/home/.zshrc"
run_setup() {
  env -u ZSH -u NVM_DIR -u XDG_STATE_HOME -u XDG_DATA_HOME -u XDG_CONFIG_HOME \
    HOME="$T/home" PATH="$T/bin:/usr/local/bin:/usr/bin:/bin" ./setup.sh "$@"
}
expect() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; exit 1; fi; }

run_setup --only shell,node --yes >"$T/first.log" 2>&1 || { cat "$T/first.log"; exit 1; }
H="$T/home"
expect "zshrc installed"          'cmp -s config/zshrc "$H/.zshrc"'
expect "old zshrc backed up"      'grep -rqs "# old file" "$H/.local/state/ubuntu-laptop-setup/backup"'
expect "plugins present"          '[[ -d "$H/.oh-my-zsh/custom/plugins/fzf-tab" && -d "$H/.oh-my-zsh/custom/themes/powerlevel10k" ]]'
expect "4 fonts"                  '[[ $(ls "$H/.local/share/fonts/MesloLGS-NF" | wc -l) == 4 ]]'
expect "node works"               '"$H"/.nvm/versions/node/v26.*/bin/node -e "process.exit(0)"'
expect "zsh starts without errors" '[[ -z "$(HOME="$H" ZDOTDIR="$H" TERM=xterm-256color script -qec "zsh -ic exit" /dev/null 2>&1 | grep -iE "not found|error|no such" )" ]]'
run_setup --only shell,node --yes >"$T/second.log" 2>&1 || { cat "$T/second.log"; exit 1; }
expect "second run changes nothing" '[[ $(find "$H/.local/state/ubuntu-laptop-setup/backup" -mindepth 1 -maxdepth 1 | wc -l) == 1 ]]'
echo "sudo was asked for:"; sort -u "$T/sudo.log"

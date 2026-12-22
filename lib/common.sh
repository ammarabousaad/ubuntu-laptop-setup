# shellcheck shell=bash
# Shared helpers: messages, dry run, backups, file installs, downloads.

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/ubuntu-laptop-setup"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/ubuntu-laptop-setup"
RUN_ID="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$STATE_DIR/backup/$RUN_ID"
DRY_RUN="${DRY_RUN:-0}"
APT_UPDATED="${APT_UPDATED:-0}"

if [[ -t 1 ]]; then
  C_G=$'\e[32m' C_Y=$'\e[33m' C_R=$'\e[31m' C_B=$'\e[1m' C_0=$'\e[0m'
else
  C_G='' C_Y='' C_R='' C_B='' C_0=''
fi

title() { printf '\n%s== %s%s\n' "$C_B" "$*" "$C_0"; }
info()  { printf '   %s\n' "$*"; }
ok()    { printf '   %sOK%s    %s\n' "$C_G" "$C_0" "$*"; }
warn()  { printf '   %sNOTE%s  %s\n' "$C_Y" "$C_0" "$*" >&2; }
fail()  { printf '   %sFAIL%s  %s\n' "$C_R" "$C_0" "$*" >&2; return 1; }
die()   { printf '%sError:%s %s\n' "$C_R" "$C_0" "$*" >&2; exit 1; }
have()  { command -v "$1" >/dev/null 2>&1; }

# Something the person has to do by hand. Shown in the final report.
manual() {
  if [[ -n "${MANUAL_FILE:-}" ]]; then printf '%s\n' "$*" >>"$MANUAL_FILE"; else info "By hand: $*"; fi
}

# Run a command, or only print it in a dry run.
run() {
  if (( DRY_RUN )); then
    printf '   would run:'; printf ' %q' "$@"; printf '\n'
  else
    "$@"
  fi
}
root() { run sudo "$@"; }

contains() { # contains WORD "list of words"
  local w
  for w in $2; do [[ "$w" == "$1" ]] && return 0; done
  return 1
}

backup_file() { # backup_file PATH  (only the first copy in each run is kept)
  local src="$1" dst="$BACKUP_DIR$1"
  [[ -e "$src" && ! -e "$dst" ]] || return 0
  run mkdir -p "$(dirname "$dst")"
  run cp -aL "$src" "$dst"
}

put_user() { # put_user SRC DST [MODE]
  local src="$1" dst="$2" mode="${3:-644}"
  if cmp -s "$src" "$dst"; then return 0; fi
  backup_file "$dst"
  run install -D -m "$mode" "$src" "$dst"
}

put_root() { # put_root SRC DST [MODE]
  local src="$1" dst="$2" mode="${3:-644}"
  if cmp -s "$src" "$dst" 2>/dev/null; then return 0; fi
  if [[ -r "$dst" ]]; then backup_file "$dst"; fi
  root install -D -m "$mode" "$src" "$dst"
}

put_root_text() { # put_root_text DST MODE  (content on stdin)
  local tmp; tmp="$(mktemp)"
  cat >"$tmp"
  put_root "$tmp" "$1" "$2"
  rm -f "$tmp"
}

pkg_installed() { [[ "$(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null)" == installed ]]; }
snap_installed() { have snap && snap list "$1" >/dev/null 2>&1; }

apt_update() {
  root apt-get update -qq
  APT_UPDATED=1
}

apt_install() {
  local p missing=()
  for p in "$@"; do pkg_installed "$p" || missing+=("$p"); done
  if (( ${#missing[@]} == 0 )); then ok "Already installed: $*"; return 0; fi
  if (( ! APT_UPDATED )); then apt_update; fi
  root env DEBIAN_FRONTEND=noninteractive apt-get install -y "${missing[@]}"
}

snap_install() {
  if ! have snap; then warn "snap is not available, skipping $1"; return 0; fi
  if snap_installed "$1"; then ok "Already installed: $1"; else root snap install "$1"; fi
}

fetch() { # fetch URL DEST
  curl -fsSL --retry 3 --connect-timeout 15 --max-time 600 -o "$2" "$1"
}

clone_at() { # clone_at URL COMMIT DIR  (keeps an existing copy)
  if [[ -d "$3/.git" ]]; then ok "Already downloaded: $(basename "$3")"; return 0; fi
  if (( DRY_RUN )); then info "would download $1 at ${2:0:10}"; return 0; fi
  mkdir -p "$3"
  git -C "$3" init -q
  git -C "$3" remote add origin "$1"
  if ! { git -C "$3" fetch -q --depth 1 origin "$2" && git -C "$3" checkout -q FETCH_HEAD; }; then
    rm -rf "$3"
    fail "Could not download $1"
  fi
}

latest_backup() { # latest_backup PATH -> newest saved copy
  local d
  for d in $(find "$STATE_DIR/backup" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -r); do
    if [[ -e "$d$1" ]]; then printf '%s\n' "$d$1"; return 0; fi
  done
  return 1
}

#!/usr/bin/env bash
# Set up an Ubuntu 26.04 laptop. Run ./setup.sh for menus, or ./setup.sh --help.
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/common.sh
source "$ROOT/lib/common.sh"
# shellcheck source=lib/detect.sh
source "$ROOT/lib/detect.sh"
# shellcheck source=lib/ui.sh
source "$ROOT/lib/ui.sh"

ORDER="shell gnome apps node asus acer legion razer laptop backup media no-crash-dump hibernate face-login fingerprint boot-menu"
PROFILE="" ONLY="" SKIP="" ACTION=install ASSUME_YES=0 UNDO_PART=""

usage() {
  cat <<'HELP'
Usage: ./setup.sh [options]

Without options, menus let you choose everything.

  --profile NAME   use profiles/NAME.conf, or a path to your own file
  --only a,b       install only these parts
  --skip a,b       leave these parts out
  --yes            do not ask. Risky parts still need to be named with --only
  --dry-run        show what would happen, change nothing
  --list           list all parts and whether they fit this computer
  --check          show what is already installed
  --undo PART      reverse one part
  --enable-face    switch on face login after 'sudo howdy test' works
  --enable-fingerprint   also use a saved fingerprint for sudo
  --help           show this help
HELP
}

need_value() { [[ $# -ge 2 && "$2" != --* ]] || die "$1 needs a value"; }

while (( $# )); do
  case "$1" in
    --profile) need_value "$@"; PROFILE="$2"; shift ;;
    --only)    need_value "$@"; ONLY="${2//,/ }"; shift ;;
    --skip)    need_value "$@"; SKIP="${2//,/ }"; shift ;;
    --undo)    need_value "$@"; ACTION=undo; UNDO_PART="$2"; shift ;;
    --yes|-y)  ASSUME_YES=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --list)    ACTION=list ;;
    --check)   ACTION=check ;;
    --enable-face) ACTION=enable-face ;;
    --enable-fingerprint) ACTION=enable-fingerprint ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; die "Unknown option: $1" ;;
  esac
  shift
done

(( EUID != 0 )) || die "Run this as your normal user, without sudo. It asks for your password when needed."
USER="${USER:-$(id -un)}"
# shellcheck disable=SC1091
os="$(. /etc/os-release && echo "$ID $VERSION_ID")"
[[ "$os" == "ubuntu 26.04" ]] || die "This supports Ubuntu 26.04 only. You have: $os"
[[ "$ACTION" == list || "$ACTION" == check ]] || mkdir -p "$STATE_DIR"

BRAND="$(detect_brand)"

for p in $ONLY $SKIP $UNDO_PART; do
  contains "$p" "$ORDER" || die "Unknown part: $p. Parts are: $ORDER"
done

load_profile() {
  local f="$1"
  [[ "$f" == */* ]] || f="$ROOT/profiles/$1.conf"
  [[ -f "$f" ]] || die "Profile not found: $1"
  MANUAL_STEPS=()
  # shellcheck source=profiles/default.conf
  source "$f"
  export PROFILE_SETTINGS="${f%.conf}.ini"
}

# Each part is loaded in its own subshell, so parts cannot affect each other.
in_module() { # in_module PART FUNCTION
  (
    MOD_CONFIRM=""
    # shellcheck source=/dev/null
    source "$ROOT/modules/$1.sh"
    set -e
    "$2"
  )
}
show_desc()    { printf '%s' "$MOD_DESC"; }
show_confirm() { printf '%s' "$MOD_CONFIRM"; }

load_profile "${PROFILE:-default}"

case "$ACTION" in
  list|check)
    printf 'Laptop: %s %s (%s)\n\n' "$(dmi sys_vendor)" "$(dmi product_name)" "$BRAND"
    for p in $ORDER; do
      state="available"
      if ! in_module "$p" supported; then state="not for this computer"
      elif [[ "$ACTION" == check ]]; then if in_module "$p" check; then state="installed"; else state="not complete"; fi
      fi
      printf '%-15s %-22s %s\n' "$p" "$state" "$(in_module "$p" show_desc)"
    done
    exit 0 ;;
  undo)
    title "Undo: $UNDO_PART"
    if (( ! ASSUME_YES && ! DRY_RUN )); then confirm "Reverse '$UNDO_PART'?" || exit 0; fi
    in_module "$UNDO_PART" module_undo
    exit 0 ;;
  enable-face)
    in_module face-login enable_face
    exit 0 ;;
  enable-fingerprint)
    in_module fingerprint enable_fingerprint
    exit 0 ;;
esac

choose() {
  local args=() f p d
  if [[ -z "$PROFILE" ]]; then
    for f in "$ROOT/profiles/default.conf" "$ROOT"/profiles/*.conf; do
      if (( ${#args[@]} )) && [[ "$f" == */default.conf ]]; then continue; fi
      # shellcheck disable=SC1090
      args+=("$(basename "$f" .conf)" "$(source "$f"; echo "$PROFILE_DESC")")
    done
    PROFILE="$(ui_menu "Laptop setup" "Start from which profile? You can change everything on the next screens." "${args[@]}")" || exit 0
    load_profile "$PROFILE"
  fi

  args=()
  for p in $ORDER; do
    in_module "$p" supported || continue
    d=off; if contains "$p" "$PARTS"; then d=on; fi
    args+=("$p" "$(in_module "$p" show_desc)" "$d")
  done
  PARTS="$(ui_checklist "Parts" "What should be installed?" "${args[@]}")" || exit 0

  pick() { # pick VARIABLE TITLE tag desc ...
    local var="$1" t="$2" a=() cur s; shift 2
    cur="${!var}"
    while (( $# )); do s=off; if contains "$1" "$cur"; then s=on; fi; a+=("$1" "$2" "$s"); shift 2; done
    cur="$(ui_checklist "$t" "Choose what you want:" "${a[@]}")" || exit 0
    printf -v "$var" '%s' "$cur"
  }
  if contains shell "$PARTS"; then
    pick SHELL_PLUGINS "Terminal extras" \
      autosuggestions "Grey suggestions from your history" \
      syntax-highlighting "Colors commands while you type" \
      fzf-tab "Searchable menu when you press Tab" \
      smart-cd "zoxide: jump to folders with 'z name'" \
      history "Atuin: searchable history on Ctrl+R, stored locally" \
      modern-tools "eza, bat, fd, ripgrep, btop"
  fi
  if contains gnome "$PARTS"; then
    pick EXTENSIONS "GNOME extensions" \
      blur "Blur my Shell: glass look for bar, dock and overview" \
      vitals "Vitals: CPU, memory and network in the top bar" \
      clipboard "Copyous: clipboard history on Super+V" \
      caffeine "Caffeine: keep the screen awake" \
      just-perfection "Just Perfection: fine-tune the desktop" \
      gsconnect "GSConnect: connect your phone" \
      tiling "Tiling Shell: window layouts (replaces Ubuntu's)" \
      hibernate-button "Hibernate button in the power menu"
  fi
  if contains apps "$PARTS"; then
    pick APPS "Apps" \
      ghostty "Ghostty: fast terminal" \
      gradia "Gradia: screenshots with arrows, on Super+Shift+S" \
      1password "1Password" chrome "Google Chrome" vscode "Visual Studio Code" \
      claude-desktop "Claude Desktop" claude-code "Claude Code (terminal)" \
      docker "Docker" slack "Slack" telegram "Telegram" nordvpn "NordVPN"
  fi
  if contains backup "$PARTS"; then
    [[ -n "$BACKUP_TOOLS" ]] || BACKUP_TOOLS="timeshift deja-dup firewall"
    pick BACKUP_TOOLS "Backups and security" \
      timeshift "Timeshift: undo a broken system update" \
      deja-dup "Deja Dup: back up your own files" \
      firewall "Firewall: block incoming connections"
  fi
  if contains media "$PARTS"; then
    [[ -n "$MEDIA_APPS" ]] || MEDIA_APPS="vlc obs-studio gimp flameshot"
    pick MEDIA_APPS "Media apps" vlc "VLC: video player" obs-studio "OBS Studio: screen recording" \
      gimp "GIMP: photo editing" flameshot "Flameshot: draw directly on the screen"
  fi
}

if [[ -n "$ONLY" ]]; then
  PARTS="$ONLY"
elif (( ! ASSUME_YES && ! DRY_RUN )); then
  [[ -t 0 && -t 1 ]] || die "No terminal for the menus. Use --profile NAME --yes, or --only."
  have whiptail || die "Menus need whiptail: sudo apt install whiptail"
  choose
fi

RUN_PARTS=()
for p in $ORDER; do
  if contains "$p" "$PARTS" && ! contains "$p" "$SKIP"; then RUN_PARTS+=("$p"); fi
done
(( ${#RUN_PARTS[@]} )) || { echo "Nothing selected."; exit 0; }

title "Summary"
info "Laptop: $(dmi sys_vendor) $(dmi product_name)"
info "Parts:  ${RUN_PARTS[*]}"
for v in SHELL_PLUGINS:shell EXTENSIONS:gnome APPS:apps NODE_VERSIONS:node; do
  if contains "${v#*:}" "${RUN_PARTS[*]}"; then n="${v%:*}"; info "  ${v#*:}: ${!n}"; fi
done
if (( DRY_RUN )); then info "Dry run: nothing will be changed."
elif (( ! ASSUME_YES )); then confirm "Start?" || exit 0
fi

TMP="$(mktemp -d)"
MANUAL_FILE="$TMP/manual"; : >"$MANUAL_FILE"
KEEPALIVE=""
cleanup() { if [[ -n "$KEEPALIVE" ]]; then kill "$KEEPALIVE" 2>/dev/null || true; fi; rm -rf "$TMP"; }
trap cleanup EXIT
if (( ! DRY_RUN )); then
  sudo -v || die "Your password is needed to install software"
  (while sleep 60; do sudo -n true 2>/dev/null || exit; done) &
  KEEPALIVE=$!
fi

DONE=() SKIPPED=() FAILED=()
for p in "${RUN_PARTS[@]}"; do
  title "$(in_module "$p" show_desc)"
  if ! in_module "$p" supported; then
    info "Not for this computer, skipped"; SKIPPED+=("$p (not for this computer)"); continue
  fi
  question="$(in_module "$p" show_confirm)"
  if [[ -n "$question" ]] && (( ! DRY_RUN )) && ! in_module "$p" check; then
    warn "$question"
    if (( ASSUME_YES )); then
      if ! contains "$p" "$ONLY"; then SKIPPED+=("$p (add it with --only $p)"); continue; fi
    elif ! confirm "Install '$p'?"; then SKIPPED+=("$p (you said no)"); continue
    fi
  fi
  # 'if in_module' would turn off stop-on-error inside the part, so the result is read separately.
  set +e
  in_module "$p" module_install
  rc=$?
  set -e
  if (( rc == 0 )); then DONE+=("$p"); else FAILED+=("$p"); warn "'$p' did not finish. Continuing with the rest."; fi
done

title "Result"
if (( ${#DONE[@]} )); then ok "Done: ${DONE[*]}"; fi
for s in "${SKIPPED[@]}"; do info "Skipped: $s"; done
if (( ${#FAILED[@]} )); then printf '   %sFAIL%s  Failed: %s\n' "$C_R" "$C_0" "${FAILED[*]}"; fi
if [[ -d "$BACKUP_DIR" ]]; then info "Your previous files: $BACKUP_DIR"; fi
for s in "${MANUAL_STEPS[@]}"; do echo "$s" >>"$MANUAL_FILE"; done
if [[ -s "$MANUAL_FILE" ]]; then
  title "Still to do by hand"
  awk '!seen[$0]++ {printf "   %d. %s\n", ++n, $0}' "$MANUAL_FILE"
fi
(( ${#FAILED[@]} == 0 ))

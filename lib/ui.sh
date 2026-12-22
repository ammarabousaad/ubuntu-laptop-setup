# shellcheck shell=bash
# Menus. They draw on the terminal and print the selection.

ui_checklist() { # ui_checklist TITLE TEXT  tag desc on|off ...  -> tags, space separated
  local t="$1" x="$2"; shift 2
  local n=$(( $# / 3 )); (( n > 14 )) && n=14
  whiptail --title "$t" --notags --separate-output --checklist \
    "$x"$'\n\nSpace selects, Tab moves to the buttons, Enter confirms.' \
    $(( n + 11 )) 86 "$n" "$@" 3>&1 1>&2 2>&3 | tr '\n' ' '
  return "${PIPESTATUS[0]}"
}

ui_menu() { # ui_menu TITLE TEXT  tag desc ...
  local t="$1" x="$2"; shift 2
  whiptail --title "$t" --notags --menu "$x" 16 86 $(( $# / 2 )) "$@" 3>&1 1>&2 2>&3
}

confirm() { # confirm QUESTION  (default: no)
  local a
  read -r -p "$1 [y/N] " a </dev/tty
  [[ "$a" == [yY]* ]]
}

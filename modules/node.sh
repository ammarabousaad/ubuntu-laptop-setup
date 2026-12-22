# shellcheck shell=bash disable=SC2034
MOD_DESC="Node.js through nvm, with pnpm and Bun if chosen"
NVM_COMMIT=2c3c81460220c3164d991cfcd68f130dc85e25e2   # v0.42.0
export NVM_DIR="$HOME/.nvm"

supported() { true; }

check() {
  local v
  [[ -s "$NVM_DIR/nvm.sh" ]] || return 1
  for v in $NODE_VERSIONS; do compgen -G "$NVM_DIR/versions/node/v$v.*" >/dev/null || return 1; done
}

module_install() {
  local v g
  apt_install curl git ca-certificates libatomic1
  if [[ ! -s "$NVM_DIR/nvm.sh" ]]; then clone_at https://github.com/nvm-sh/nvm.git "$NVM_COMMIT" "$NVM_DIR"; fi
  if (( DRY_RUN )) && check; then ok "Already installed: Node $NODE_VERSIONS"; return 0; fi
  if (( DRY_RUN )); then info "would install Node $NODE_VERSIONS and: ${NODE_GLOBALS:-no extra tools}"; return 0; fi
  set +eu
  # shellcheck disable=SC1091
  source "$NVM_DIR/nvm.sh" --no-use
  for v in $NODE_VERSIONS; do
    nvm install "$v" --no-progress || { set -eu; fail "Node $v could not be installed"; }
    "$(nvm which "$v")" -e 0 || { set -eu; fail "Node $v was installed but does not start"; }
    for g in $NODE_GLOBALS; do
      if [[ -e "$(dirname "$(nvm which "$v")")/$g" ]]; then continue; fi
      npm install -g "$g" || warn "$g could not be installed for Node $v"
    done
    nvm alias default "$v" >/dev/null
  done
  set -eu
}

module_undo() { info "To remove it, delete the folder ~/.nvm"; }

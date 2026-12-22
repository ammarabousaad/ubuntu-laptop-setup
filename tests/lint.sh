#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
shellcheck -x setup.sh
shellcheck -s bash lib/*.sh modules/*.sh profiles/*.conf tests/*.sh config/hibernate/unmount-windows
python3 -m py_compile lib/*.py config/asus/keyboard-light-wake
rm -rf lib/__pycache__ config/asus/__pycache__ config/asus/*.pyc
echo "lint: ok"

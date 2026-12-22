#!/usr/bin/env bash
# Stops private data from being published. Checks every file that git would include.
set -euo pipefail
cd "$(dirname "$0")/.."
bad=0
files=()
while IFS= read -r -d '' f; do
  [[ "$f" == tests/privacy.sh ]] || files+=("$f")
done < <(git ls-files -z --cached --others --exclude-standard)

look() { # look LABEL REGEX [ALLOWED]
  local hits
  hits="$(grep -HnIE -e "$2" -- "${files[@]}" | grep -vE -e "${3:-^$}" || true)"
  if [[ -n "$hits" ]]; then printf 'FAIL %s\n%s\n' "$1" "$hits"; bad=1; fi
}
look "private key or certificate" '-----BEGIN'
look "email address" '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.(com|net|org|io|dev|fr)\b' '(aunetx|CoreCoding\.com|boerdereinar\.dev|patapon\.info|andyholmes\.github\.io|ferrarodomenico\.com|ubuntu\.com|tudmotu\.com)'
look "disk ID" '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
look "IP address" '\b[0-9]{1,3}(\.[0-9]{1,3}){3}\b' '127\.0\.0\.1'
look "hardware address" '\b([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}\b'
look "home folder of a real user" '/home/[a-z]' '/home/tester'
look "phone pairing data" 'certificate-pem|last-connection|gsconnect/device'
look "access token" '(gh[pousr]_[A-Za-z0-9]{20}|github_pat_|glpat-|sk-ant-|AKIA[0-9A-Z]{16}|xox[bp]-)'

for f in "${files[@]}"; do
  case "$f" in
    *.env|*id_rsa*|*id_ed25519*|*known_hosts*|*.pem|*backup/*|*before.ini) echo "FAIL file should not be here: $f"; bad=1 ;;
  esac
done
if (( bad )); then exit 1; fi
echo "privacy: ok (${#files[@]} files)"

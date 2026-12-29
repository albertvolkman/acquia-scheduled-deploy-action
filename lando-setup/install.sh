#!/usr/bin/env bash
set -euo pipefail

binary=${1:?Lando binary path required}
digest=05a62269cef257eda005b8160de4e298f7157367a692a6f2c5a9f263331646da
verify() { printf '%s  %s\n' "$digest" "$1" | sha256sum --check --status; }

if [[ ! -f "$binary" ]] || ! verify "$binary"; then
  mkdir -p -- "$(dirname "$binary")"
  download=$(mktemp "${binary}.XXXXXXXX")
  trap 'rm -f -- "$download"' EXIT
  curl -fsSL --retry 4 --retry-all-errors -o "$download" https://github.com/lando/core/releases/download/v3.26.7/lando-linux-x64-v3.26.7
  verify "$download" || { echo 'Lando 3.26.7 checksum mismatch' >&2; exit 1; }
  mv -f -- "$download" "$binary"
fi
chmod +x "$binary"

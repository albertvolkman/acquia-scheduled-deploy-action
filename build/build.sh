#!/usr/bin/env bash
# Build the deployable tree in a clean checkout.
set -euo pipefail

export COMPOSER_EXIT_ON_PATCH_FAILURE=1
read -r -a flags <<<"${COMPOSER_FLAGS:---no-interaction}"
composer install "${flags[@]}"
unset COMPOSER_AUTH

executables=()
# shellcheck source=artifact-manifest.sh
source "$(dirname "${BASH_SOURCE[0]}")/../artifact-manifest.sh"
for copy in "${copies[@]}"; do
  dest="${copy%%=*}"
  mkdir -p "$(dirname "$dest")"
  cp -f -- "${copy#*=}" "$dest"
done
for path in "${executables[@]}"; do
  chmod +x "$path"
done

scripts/ci-build-themes

# A nested .git would commit as an empty gitlink instead of package files.
find . -mindepth 2 -name .git -prune -exec rm -rf {} +

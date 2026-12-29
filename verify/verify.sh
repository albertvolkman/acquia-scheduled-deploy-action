#!/usr/bin/env bash
# Refuse to ship a built tree that is incomplete or holds a credential.
# Usage: verify.sh <tree> <source-sha>, run from a checkout containing <source-sha>.
set -euo pipefail

tree="${1:?tree is required}"
sha="${2:?source sha is required}"
errors=0
fail() { echo "verify-artifact: $*" >&2; errors=$((errors + 1)); }

tree_path=$(cd "$tree" && pwd)
scratch=$(mktemp -d)
index="$scratch/index"
trap 'rm -rf -- "$scratch" 2>/dev/null || true' EXIT
g() {
  GIT_INDEX_FILE="$index" git --work-tree="$tree_path" \
    -c core.autocrlf=false -c core.fileMode=true -c core.symlinks=true "$@"
}

file_mode() { if [ -x "$1" ]; then echo 100755; else echo 100644; fi; }

required_files=() executables=() htaccess_markers=()
links=() libraries=() asset_skip=() prune_extra=()
# shellcheck source=artifact-manifest.sh
source "$(dirname "${BASH_SOURCE[0]}")/../artifact-manifest.sh"

# Every tracked path must keep its content, type and mode. Composer rewrites only composer.lock.
g read-tree "$sha"
lock_mode=$(g ls-files -s -- composer.lock | cut -c1-6)
if [[ -n "$lock_mode" ]]; then
  lock="$tree/composer.lock"
  [[ -f "$lock" && ! -L "$lock" && -s "$lock" && "$(file_mode "$lock")" == "$lock_mode" ]] || fail "invalid tracked composer.lock"
fi
g update-index -q --refresh >/dev/null || true
ignore=(-e composer.lock)
for copy in "${copies[@]}"; do
  ignore+=(-e "${copy%%=*}")
done
changed=$(g diff-files --name-only | { grep -vxF "${ignore[@]}" || true; })
[ -z "$changed" ] || fail "differs from source: $(printf '%s\n' "$changed" | sed -n '1,20p' | tr '\n' ' ')"

for copy in "${copies[@]}"; do
  path="${copy%%=*}"
  source="${copy#*=}"
  mode=$(g ls-files -s -- "$path" | cut -c1-6)
  [ -n "$mode" ] || mode=$(g ls-tree "$sha" -- "$source" | cut -c1-6)
  if [ ! -f "$tree/$path" ] || [ -L "$tree/$path" ] \
    || [ "$mode" != "$(file_mode "$tree/$path")" ] \
    || [ "$(g hash-object --path="$source" "$tree/$path")" != "$(g rev-parse "$sha:$source")" ]; then
    fail "not a copy of $source: $path"
  fi
done

for path in "${required_files[@]}"; do
  [[ -f "$tree/$path" && -s "$tree/$path" ]] || fail "missing or empty built file: $path"
done
for path in "${executables[@]}"; do
  [ -f "$tree/$path" ] && [ -x "$tree/$path" ] || fail "not executable: $path"
done
for marker in "${htaccess_markers[@]}"; do
  grep -qF -- "$marker" "$tree/docroot/.htaccess" || fail "docroot/.htaccess is missing $marker"
done
for pair in "${links[@]}"; do
  path="${pair%%=*}"
  link="$tree/$path"
  if [ ! -L "$link" ] || [ "$(readlink "$link")" != "${pair#*=}" ] || [ ! -d "$link" ]; then
    fail "broken or misdirected link: $path"
  fi
done

for library in "${libraries[@]}"; do
  theme="${library%/*}"
  assets=$(sed -nE "s/^[[:space:]]+['\"]?([^/ :'\"#][^ :'\"]*\.(css|js))['\"]?[[:space:]]*:.*/\1/p" "$tree/$library" | sort -u)
  [ -n "$assets" ] || fail "no local assets declared in $library"
  while IFS= read -r asset; do
    [ -n "$asset" ] || continue
    path="$theme/$asset"
    for skip in "${asset_skip[@]}"; do
      [ "$path" != "$skip" ] || continue 2
    done
    [[ -f "$tree/$path" && -s "$tree/$path" ]] || fail "missing or empty theme asset: $path"
  done <<<"$assets"
done

# Composer records the commit it installed from, so this ties the tree to the source SHA.
reference=$(awk -F"'" '$2 == "reference" { print $4; exit }' "$tree/vendor/composer/installed.php" 2>/dev/null || true)
[ "$reference" = "$sha" ] || fail "installed.php root reference '$reference' is not $sha"

# Exact paths, not basenames: a first-party directory named core or vendor is still scanned.
first_party() {
  local prune=() path
  for path in vendor docroot/core docroot/modules/contrib docroot/themes/contrib docroot/profiles/contrib "${prune_extra[@]}"; do
    prune+=(-path "$tree/$path" -o)
  done
  find "$tree" \( "${prune[@]}" -false \) -prune -o "$@"
}

auth=$(first_party -name auth.json -print)
[ -z "$auth" ] || fail "auth.json would ship a Composer credential: $auth"

nested=$(find "$tree" -mindepth 2 -name .git -print -quit)
[ -z "$nested" ] || fail "nested .git would commit as a gitlink: $nested"

rejected=$(find "$tree" -name '*.rej' -not -path '*/node_modules/*' -print -quit)
[ -z "$rejected" ] || fail "half-applied patch: $rejected"

leaks=$(first_party -type f -print0 | xargs -0 bash -c '
  grep -IlE "gh[ps]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{22,}" -- "$@" || [ "$?" = 1 ]
' scan)
[ -z "$leaks" ] || fail "GitHub token found in: $leaks"

if [ -f scripts/verify-artifact.local ]; then
  bash scripts/verify-artifact.local "$tree" "$sha" || fail "site checks failed"
fi

if [ "$errors" -gt 0 ]; then
  echo "verify-artifact: $errors problem(s)" >&2
  exit 1
fi
echo "verify-artifact: ok"

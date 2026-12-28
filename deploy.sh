#!/usr/bin/env bash
set -euo pipefail

fail() { printf '::error::%s\n' "$1" >&2; exit 1; }
[[ "$DRY_RUN" == "true" || "$DRY_RUN" == "false" ]] || fail "dry-run must be true or false"
[[ -n "$TARGET" && "$TARGET" != -* ]] || fail "target is required and must not begin with a dash"
case "$OPERATION" in
  switch)  switch_target="$TARGET" ;;
  deploy)  ;;
  promote)
    [[ "$SOURCE" != "$TARGET" ]] || fail "source and target must differ"
    switch_target="$SOURCE"
    ;;
  *) fail "operation must be switch, deploy or promote" ;;
esac
if [[ "$OPERATION" != switch ]]; then
  [[ -n "$SOURCE" && "$SOURCE" != -* ]] || fail "source is required for deploy or promote"
fi
if [[ "$OPERATION" != deploy ]]; then
  [[ -n "$REF" && "$REF" != -* ]] || fail "ref is required for switch or promote"
fi
if [[ "$DRY_RUN" == true ]]; then
  [[ "$OPERATION" == deploy ]] || printf 'Dry run: switch %s to %s\n' "$switch_target" "$REF"
  [[ "$OPERATION" == switch ]] || printf 'Dry run: deploy %s to %s\n' "$SOURCE" "$TARGET"
  exit 0
fi
[[ -n "$API_KEY" && -n "$API_SECRET" ]] || fail "API key and secret are required for live runs"
export -n API_KEY API_SECRET
umask 077
workdir=$(mktemp -d "${RUNNER_TEMP:-/tmp}/acli.XXXXXX")
# Remove the SDK token cache first. A late writer must not fail a finished deploy.
trap '
  rm -rf -- "$workdir/cache" 2>/dev/null || true
  rm -rf -- "$workdir" 2>/dev/null || true
' EXIT
export HOME="$workdir" XDG_CONFIG_HOME="$workdir/config" XDG_CACHE_HOME="$workdir/cache"
acli=("$CLI_PATH")
if [[ -z "$CLI_PATH" ]]; then
  command -v php >/dev/null || fail "PHP is required"
  curl -fsSL --retry 3 -o "$workdir/acli.phar" https://github.com/acquia/cli/releases/download/4.4.0/acli.phar
  printf '%s  %s\n' '86af4d5a31b7bd8250ae1a028c8d99729a2219d434102d9b1dfc552ece5d4f63' "$workdir/acli.phar" | sha256sum --check --status || fail "Acquia CLI checksum mismatch"
  acli=(php "$workdir/acli.phar")
fi
run_acli() {
  ACLI_KEY="$API_KEY" ACLI_SECRET="$API_SECRET" "${acli[@]}" "$@" --task-wait --no-interaction
}
if [[ "$OPERATION" != deploy ]]; then
  run_acli api:environments:code-switch "$switch_target" "$REF"
fi
if [[ "$OPERATION" != switch ]]; then
  run_acli api:environments:code-deploy "$TARGET" "$SOURCE"
fi

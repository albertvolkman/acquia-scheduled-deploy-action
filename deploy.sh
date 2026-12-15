#!/usr/bin/env bash
set -euo pipefail

fail() { printf '::error::%s\n' "$1" >&2; exit 1; }
[[ "$DRY_RUN" == "true" || "$DRY_RUN" == "false" ]] || fail "dry-run must be true or false"
[[ -n "$TARGET" && "$TARGET" != -* ]] || fail "target is required and must not begin with a dash"
[[ "$OPERATION" == "switch" || "$OPERATION" == "deploy" ]] || fail "operation must be switch or deploy"
if [[ "$OPERATION" == "switch" ]]; then [[ -n "$REF" && "$REF" != -* ]] || fail "ref is required for switch"; fi
if [[ "$OPERATION" == "deploy" ]]; then [[ -n "$SOURCE" && "$SOURCE" != -* ]] || fail "source is required for deploy"; fi
if [[ "$DRY_RUN" == "true" ]]; then printf 'Dry run: %s targeting %s\n' "$OPERATION" "$TARGET"; exit 0; fi
[[ -n "$API_KEY" && -n "$API_SECRET" ]] || fail "API key and secret are required for live runs"
workdir=$(mktemp -d "${RUNNER_TEMP:-/tmp}/acli.XXXXXX")
trap 'rm -rf -- "$workdir"' EXIT
export HOME="$workdir" XDG_CONFIG_HOME="$workdir/config" XDG_CACHE_HOME="$workdir/cache"
acli=("$CLI_PATH")
if [[ -z "$CLI_PATH" ]]; then command -v php >/dev/null || fail "PHP is required"; fi
if [[ -z "$CLI_PATH" ]]; then curl -fsSL --retry 3 -o "$workdir/acli.phar" https://github.com/acquia/cli/releases/download/4.4.0/acli.phar; fi
if [[ -z "$CLI_PATH" ]]; then printf '%s  %s\n' '86af4d5a31b7bd8250ae1a028c8d99729a2219d434102d9b1dfc552ece5d4f63' "$workdir/acli.phar" | sha256sum --check --status || fail "Acquia CLI checksum mismatch"; fi
if [[ -z "$CLI_PATH" ]]; then acli=(php "$workdir/acli.phar"); fi
"${acli[@]}" auth:login --key="$API_KEY" --secret="$API_SECRET" --no-interaction
unset API_KEY API_SECRET
if [[ "$OPERATION" == "switch" ]]; then "${acli[@]}" api:environments:code-switch "$TARGET" "$REF" --task-wait --no-interaction; else "${acli[@]}" api:environments:code-deploy "$TARGET" "$SOURCE" --task-wait --no-interaction; fi

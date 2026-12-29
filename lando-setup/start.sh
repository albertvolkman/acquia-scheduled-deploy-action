#!/usr/bin/env bash
set -euo pipefail

app=$(ruby -ryaml -e 'puts YAML.load_file(".lando.yml").fetch("name")')
[[ "$app" =~ ^[[:alnum:]_.-]+$ ]] || { echo 'Invalid Lando app name' >&2; exit 1; }
lock="$HOME/.lando/cache/$app.build.lock"

compose=$(docker info --format '{{range .ClientInfo.Plugins}}{{if eq .Name "compose"}}{{.Path}}{{end}}{{end}}')
if [[ -f "$compose" ]]; then
  export LANDO_ORCHESTRATOR_BIN="$compose"
  echo "LANDO_ORCHESTRATOR_BIN=$compose" >> "$GITHUB_ENV"
fi

retry() {
  local attempt
  for attempt in 1 2 3; do
    if "$@"; then return 0; fi
    if [[ $attempt -lt 3 ]]; then sleep 5; fi
  done
  echo "Failed after three attempts: $*" >&2
  return 1
}

start() {
  lando start || return 1
  [[ -f "$lock" ]] || { echo "Lando build lock missing: $lock" >&2; return 1; }
}

retry lando setup --skip-install-ca --yes
sudo cp "$HOME/.lando/certs/LandoCA.crt" /usr/local/share/ca-certificates/
sudo update-ca-certificates
retry start

#!/usr/bin/env bash
# Decide whether this ref deploys, and where. Writes deploy, kind, target and environment to GITHUB_OUTPUT.
set -euo pipefail

prefix="${ARTIFACT_PREFIX:-gha-build-}"
target="$prefix$REF_NAME"
git check-ref-format "refs/$REF_TYPE/$target" || { echo "Invalid target ref: $target" >&2; exit 1; }
kind=branch
environment=acquia-deploy-feature
deploy=false

if [ "$REF_TYPE" = tag ]; then
  kind=tag
  environment=acquia-deploy
  [[ "$REF_NAME" =~ $TAG_REGEX ]] && deploy=true
elif [[ " $RELEASE_BRANCHES " == *" $REF_NAME "* ]]; then
  environment=acquia-deploy
  deploy=true
elif [ "$EVENT_NAME" = workflow_dispatch ]; then
  deploy=true
fi

echo "$REF_TYPE $REF_NAME -> deploy=$deploy target=$target"
{
  echo "deploy=$deploy"
  echo "kind=$kind"
  echo "target=$target"
  echo "environment=$environment"
} >> "$GITHUB_OUTPUT"

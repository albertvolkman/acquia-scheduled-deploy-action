#!/usr/bin/env bash
# Commit a built tree to the Acquia repo: branches stack on their last build, tags are parentless and immutable.
# Usage: push.sh <tree> <branch|tag> <target-ref> <source-ref> <source-sha>
set -euo pipefail

tree=$(cd "${1:?tree is required}" && pwd)
kind="${2:?kind is required}"
[[ "$kind" == branch || "$kind" == tag ]] || { echo "kind must be branch or tag" >&2; exit 1; }
target="${3:?target ref is required}"
source_ref="${4:?source ref is required}"
sha="${5:?source sha is required}"
remote="${ACQUIA_GIT_URL:?ACQUIA_GIT_URL is required}"
message="GitHub Actions run ${GITHUB_RUN_ID:-local}: build of $sha ($source_ref)"

# The commits endpoint peels annotated tags, so this always compares commit SHAs.
source_head() {
  local namespace=heads
  [ "$kind" = tag ] && namespace=tags
  gh api "repos/$GITHUB_REPOSITORY/commits/$namespace/$(jq -rn --arg ref "$source_ref" '$ref | @uri')" --jq .sha
}

umask 077
: "${ACQUIA_KNOWN_HOSTS:?Set ACQUIA_KNOWN_HOSTS to the verified Acquia SSH host keys}"
: "${ACQUIA_DEPLOY_SSH_KEY:?Set the ACQUIA_DEPLOY_SSH_KEY environment secret}"
gitdir=$(mktemp -d "${RUNNER_TEMP:?RUNNER_TEMP is required}/acquia.XXXXXX")
# Remove the SSH key before Git scratch cleanup, which can race a late writer.
trap '
  rm -f -- "$gitdir/key"
  rm -rf -- "$gitdir" 2>/dev/null || true
' EXIT
printf '%s\n' "$ACQUIA_KNOWN_HOSTS" > "$gitdir/known_hosts"
printf '%s\n' "$ACQUIA_DEPLOY_SSH_KEY" > "$gitdir/key"
unset ACQUIA_DEPLOY_SSH_KEY
export GIT_SSH_COMMAND="ssh -i \"$gitdir/key\" -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=\"$gitdir/known_hosts\""

g() {
  git --git-dir="$gitdir" --work-tree="$tree" \
    -c core.excludesFile=/dev/null -c core.autocrlf=false -c core.fileMode=true -c core.symlinks=true \
    -c gc.auto=0 -c maintenance.auto=false \
    -c user.name="AMA Deploy (GitHub Actions)" -c user.email="ci@ama-assn.org" "$@"
}
git init -q --bare "$gitdir"
git --git-dir="$gitdir" config core.bare false
g add -A -f .
built=$(g write-tree)

if [ "$kind" = tag ]; then
  head=$(source_head)
  if [ "$head" != "$sha" ]; then
    echo "Refusing to publish: tag $source_ref is at $head, not $sha." >&2
    exit 1
  fi
  if [ -n "$(g ls-remote "$remote" "refs/tags/$target")" ]; then
    g fetch -q --depth 1 "$remote" "+refs/tags/$target:refs/remotes/acquia/tag"
    if [ "$(g rev-parse "refs/remotes/acquia/tag^{tree}")" = "$built" ]; then
      echo "$target already holds this build."
      exit 0
    fi
    echo "Refusing to replace existing tag $target with different contents." >&2
    exit 1
  fi
  commit=$(g commit-tree "$built" -m "$message")
  g push -q "$remote" "$commit:refs/tags/$target"
  echo "Pushed tag $target at $commit."
  exit 0
fi

first_tip=""
for attempt in 1 2 3; do
  # Re-checked every attempt: re-running an old run must not put superseded code back on a tracked branch.
  head=$(source_head)
  if [ "$head" != "$sha" ]; then
    echo "Skipping: $source_ref is now at $head, not $sha."
    exit 0
  fi

  tip=$(g ls-remote "$remote" "refs/heads/$target" | cut -f1)
  parent=()
  if [ -n "$tip" ]; then
    g fetch -q --depth 1 "$remote" "+refs/heads/$target:refs/remotes/acquia/current"
    if [ "$(g rev-parse "$tip^{tree}")" = "$built" ]; then
      echo "$target already holds this build."
      exit 0
    fi
    parent=(-p "$tip")
  fi

  # Pushes to a target are serialized, so another writer's commit may be newer: never stack this tree on it.
  if [ "$attempt" -eq 1 ]; then
    first_tip="$tip"
  elif [ "$tip" != "$first_tip" ]; then
    echo "Refusing to push: $target moved to $tip while this run was publishing." >&2
    exit 1
  fi

  commit=$(g commit-tree "$built" "${parent[@]}" -m "$message")
  if g push -q "$remote" "$commit:refs/heads/$target"; then
    echo "Pushed $target at $commit."
    exit 0
  fi
  echo "Push attempt $attempt failed." >&2
  sleep $((attempt * ${PUSH_RETRY_DELAY:-5}))
done
echo "Could not push $target." >&2
exit 1

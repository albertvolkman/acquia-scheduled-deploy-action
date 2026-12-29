# Behat with a cached database

Use `.github/workflows/behat-sharded.yml` when several runners should test the
same prepared database. The shared workflow plans a matrix from the caller's
`features/*.feature` files. It balances files by measured runtime, assigns the
median measured runtime to new features and falls back to scenario counts and
examples rows when no timings exist. It caps the number of shards at the
number of files and runs them with `fail-fast: false`.

## AMA caller

Replace the CI orchestration in AMA's `.github/workflows/ci.yml` with this caller.
Keep its deploy workflow separate. The shared workflow owns per-ref concurrency,
including cancellation of superseded runs outside the default branch.

```yaml
name: CI
on:
  push:
    branches: ['**']
    tags: ['**']
  schedule:
    - cron: '0 4 * * *'
  workflow_dispatch:

jobs:
  ci:
    permissions:
      contents: read
      actions: write
    uses: albertvolkman/acquia-scheduled-deploy-action/.github/workflows/behat-sharded.yml@v1.2.0
    with:
      profile: ama-one
      shard-count: 4
      db-sync-site: one
    secrets:
      ACQUIA_API_ENV_UUID: ${{ secrets.ACQUIA_API_ENV_UUID }}
      ACQUIA_API2_KEY: ${{ secrets.ACQUIA_API2_KEY }}
      ACQUIA_API2_SECRET: ${{ secrets.ACQUIA_API2_SECRET }}
      ACQUIA_REPO: ${{ secrets.ACQUIA_REPO }}
```

The cache-pruning job alone requests `actions: write`. It runs on the default
branch after a successful base build, without checking out site code. Scope
this workflow to repositories where the CI cache and one-day artifacts may
hold the site's database and migrated files. The planner rejects PR events
before checkout or cache lookup.

## Site-owned setup

The shared `lando-setup` action prepares the runner, verifies Lando 3.26.7,
restores the Docker, orchestrator and Composer caches, installs the CA and
retries startup until the app's build lock exists. The sharded workflow keeps
AMA's Lando version and cache keys so existing snapshots can use the same MySQL
image. Keep `.lando.yml`, executable `scripts/generate-lando-local`,
`.behat.artifact.yml`, ChromeDriver and the Drupal database scripts in AMA.

With `db-sync-site: one`, the workflow prints MySQL settings (best effort) and
runs `scripts/ci-db-sync -a one` with a 50-minute timeout. Content import and
export share the remainder of the 60-minute job. Put only the content import
in executable `scripts/ci-db-build`. Callers that already sync inside this
hook can omit `db-sync-site` to run the combined hook once.

```bash
#!/usr/bin/env bash
set -euo pipefail
lando drush --uri=ama-assn.org en ama_migration -y
lando drush --uri=ama-assn.org migrate-import -y --execute-dependencies --group=ama_one_test
```

Extract the test theme build from the old shard action into executable
`scripts/ci-behat-build-themes`:

```bash
#!/usr/bin/env bash
set -euo pipefail
cd docroot/themes/custom/ama_one/components
lando npmlocal install
lando gulplocal
```

The shared runner invokes `lando behat` with the selected profile and the exact
feature paths assigned to its shard. Only the initial attempt writes JUnit.
Failed scenarios may run twice more with `--rerun`, always within that shard.
A third failure fails the job. Available JUnit files feed the next push even
when a shard fails. The timing job prints the ten slowest measured features
and caches the full timing list.

Once the caller passes, retire AMA's `.github/actions/lando-setup`,
`.github/actions/behat-shard`,
`scripts/plan-behat-shards.sh`, `scripts/aggregate-behat-timings` and
`scripts/ci-prune-db-cache` after checking their remaining callers.

## Snapshot lifecycle

| Event | Database work | Test work |
| --- | --- | --- |
| Push with today's or yesterday's base | Restore the selected cache key in each shard, then run `ci-db-restore` and `ci-db-delta`. | All shards run. |
| Push with no recent base | Build once, run `ci-db-export` and pass that build's artifact ID to every shard. Run `ci-db-restore` on the exported base. | All shards run after a successful build. |
| Schedule or manual dispatch | Build today's base if absent. Only the default branch saves a shared base and prunes expired daily caches. | No shards run. |

The planner reuses AMA's `behat-timings-` and `built-db-v2-YYYY-MM-DD` cache
families. A snapshot contains `artifacts/built_db_data.tar.gz`,
`artifacts/built_files.tar.gz` and `artifacts/built_db_inputs.txt`. Keep the
MySQL image compatible across snapshot builds and all restoring runners.
Before retiring the old CI, compare one warm push, one cache miss, and a
maintenance run. Update any required check names to the new job names.

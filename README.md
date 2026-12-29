# Acquia deployment actions

## Build and publish

Sites following the shared workflows on `main` pick up changes to both the workflows and their component actions. The shared workflows reference this repository's actions at `@main`. Run `scripts/test-workflows` to check those references and the promotion contract.
The [migration plan](plan.md) contains the five site patches, manifests, theme
scripts, local checks and proof. Jobs run on Linux with Bash and Git.

| Action | Contract |
| --- | --- |
| `resolve` | Set `release-branches` (space separated), `release-tag-regex` and `artifact-prefix`. Use its four outputs for the build condition, protected environment and serialized push target. |
| `build` | Set up PHP, Composer, Node and any site-specific tools first. Supply `composer-flags` as space-separated arguments and scope `COMPOSER_AUTH` to this step. The site owns executable `scripts/ci-build-themes`. |
| `verify` | Check out the same source SHA and run once after build and once after unpacking with `tree` set to the unpacked directory. Keep the manifest and optional Bash hook in the site checkout. |
| `push` | Pass `tree`, `kind`, `target`, `git-url`, `known-hosts` and the environment secret `ssh-key`. Grant contents read for the source check. The runner needs gh, jq and OpenSSH. |

The build and verification steps source `.github/acquia-artifact.sh` from the site.
Use Bash arrays of relative paths. Write copies as `destination=source` and links
as `link=literal-relative-target`. Sites with the standard Drupal multisite layout
can list their directory names in `multisite_sites`. For example,
`multisite_sites=(chesites in_full_health release_the_pressure)` adds the shared
`sites.php` and each site's settings, pipeline settings, services and memcache
copies. Use `copies` for additional paths. Both build and verify read `copies` and
`executables`. The verifier checks `required_files`, `htaccess_markers`, `links`
and `libraries`, skips exact theme asset paths in `asset_skip`, and prunes exact
third-party directories in `prune_extra`. Omitted arrays are empty. Put other
checks in `scripts/verify-artifact.local`, which receives the tree path and SHA.
Keep trusted host pins and the deploy key outside the artifact.

## Scheduled promotion

Use one scheduled job to switch development to a Git branch, wait for Acquia to finish, and promote development to staging. If the switch fails, the action exits before promotion.

## Site workflow

Save this example in the site's `.github/workflows/` directory. Set the schedule in the site repository.

```yaml
name: Promote development to staging
on:
  schedule:
    - cron: '30 2 * * *'
  workflow_dispatch:

permissions: {}

jobs:
  promote:
    uses: albertvolkman/acquia-scheduled-deploy-action/.github/workflows/promote.yml@main
```

For a custom artifact prefix, set `ARTIFACT_PREFIX` in the site repository or its organization. Both shared workflows default to `gha-build-`. Deploy accepts an explicit `artifact-prefix` override and promotion accepts a full `ref` override. In the site's `acquia-promote` environment, set `ACQUIA_DEV_ENV_ID` and `ACQUIA_TEST_ENV_ID`. Confirm the branch and environment IDs in a dry run, then set the environment secrets `ACQUIA_API2_KEY` and `ACQUIA_API2_SECRET` and the variable `ACQUIA_PROMOTE_LIVE=true`.

## Operations

| Operation | Required inputs | Effect |
| --- | --- | --- |
| `switch` | `target`, `ref` | Switch the target to the branch or tag. |
| `deploy` | `source`, `target` | Deploy the source environment's code to the target. |
| `promote` | `source`, `target`, `ref` | Switch the source to the ref, then deploy its code to the target. |

Each command waits for the Acquia task. A failed deployment leaves the successful source switch in place. A new run starts with the switch again. Use a single writer for the source during promotion.

`dry-run` defaults to `true`. Live operations require `dry-run: 'false'`, `api-key` and `api-secret`. The runner needs Linux, Bash, curl, sha256sum and PHP. The action verifies the SHA-256 of the downloaded Acquia CLI PHAR. To supply a trusted preinstalled executable, set `cli-path`. The action passes `ACLI_KEY` and `ACLI_SECRET` to the CLI through its environment and skips `auth:login`.

The SDK caches a bearer token in the temporary home. Cleanup is best effort. Use an ephemeral runner because a failed removal can leave the token accessible to the runner account.

Run `scripts/test` locally with Bash, Git and jq. It uses a mock CLI, a stub GitHub API and local Git remotes. The smoke workflow runs the same offline checks and a composite dry run. A live Acquia pilot is still pending.

## Reusable pipeline workflows

Sites with a local `scripts/test-ci-contract` can call `.github/workflows/contract.yml@main` in a `contract` job and set `needs: contract` on deploy.

Call `.github/workflows/deploy.yml` to build one archive, verify it in a
fresh job, and push that same verified archive to Acquia. Sites can set
`behat-profiles` to a JSON array such as `["default","joe"]` to require all
profile and feature shards before the push. Set `test-only: true` for manual
validation without resolving or pushing a deployment ref.

Synthetic shards use Ubuntu 22.04, Apache with PHP-FPM (256 MB), and an
isolated MySQL 8 database. The workflow downloads the original artifact by ID,
checks its SHA-256, and unpacks a test copy at `/var/www/behat`. It serves
`docroot` on port 8080. The site hook `scripts/ci-behat-bootstrap <profile>`
prepares that profile using the disposable `behat_<profile>` database at
`127.0.0.1:3307` (user and password `behat`). The shard runner passes Behat
arguments to `scripts/ci-behat` and uploads the first attempt's JUnit.
Version 2 changes the standalone synthetic Behat workflow to require a
same-run artifact ID, its verified digest and profiles.

Use `.github/workflows/promote.yml` for a scheduled promotion caller. It runs
in the caller's `acquia-promote` environment so the caller supplies its own
environment variables and secrets. Live promotion requires a schedule or manual
dispatch on `main` or `develop` with `ACQUIA_PROMOTE_LIVE=true`. Any explicit
source and target must match the environment's configured IDs for a live run.
Other events and forced dry runs validate and preview the requested operation.

Sites that test against a prepared database can call
[`behat-sharded.yml`](behat-shards/README.md) for parallel feature shards,
a daily database snapshot, scoped retries and JUnit timing feedback.
The v2.1.0 snapshot workflow requires the caller's `BEHAT_SNAPSHOT_KEY`
secret and retains its pinned Lando runtime.

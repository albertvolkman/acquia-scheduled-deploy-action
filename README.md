# Acquia scheduled deploy action

Use one scheduled job to switch development to a Git branch, wait for Acquia to finish, and promote development to staging. If the switch fails, the action exits before promotion.

## Site workflow

Save this example in the site's `.github/workflows/` directory. Replace `COMMIT_SHA` with a reviewed full commit SHA. Set the schedule in the site repository.

```yaml
name: Promote development to staging
on:
  schedule:
    - cron: '30 2 * * *'
  workflow_dispatch:

permissions: {}
concurrency:
  group: acquia-promote
  cancel-in-progress: false

jobs:
  promote:
    runs-on: ubuntu-24.04
    environment: acquia-promote
    steps:
      - uses: albertvolkman/acquia-scheduled-deploy-action@COMMIT_SHA
        with:
          operation: promote
          source: ${{ vars.ACQUIA_DEV_ENV_ID }}
          target: ${{ vars.ACQUIA_TEST_ENV_ID }}
          ref: gha-build-develop
          dry-run: ${{ vars.ACQUIA_PROMOTE_LIVE != 'true' }}
          api-key: ${{ secrets.ACQUIA_API2_KEY }}
          api-secret: ${{ secrets.ACQUIA_API2_SECRET }}
```

Configure the two environment IDs as GitHub environment variables. A dry run validates inputs and prints the planned operations without contacting Acquia. Confirm the branch exists and the environment IDs are correct before setting the two environment secrets and `ACQUIA_PROMOTE_LIVE=true`. Use the Acquia API credentials for the application. The Git push key belongs to the upstream build job.

## Operations

| Operation | Required inputs | Effect |
| --- | --- | --- |
| `switch` | `target`, `ref` | Switch the target to the branch or tag. |
| `deploy` | `source`, `target` | Deploy the source environment's code to the target. |
| `promote` | `source`, `target`, `ref` | Switch the source to the ref, then deploy its code to the target. |

Each command waits for the Acquia task. A failed deployment leaves the successful source switch in place. A new run starts with the switch again. Use a single writer for the source during promotion.

`dry-run` defaults to `true`. Live operations require `dry-run: 'false'`, `api-key` and `api-secret`. The runner needs Linux, Bash, curl, sha256sum and PHP. The action verifies the SHA-256 of the downloaded Acquia CLI PHAR. To supply a trusted preinstalled executable, set `cli-path`. The action passes `ACLI_KEY` and `ACLI_SECRET` to the CLI through its environment and skips `auth:login`.

The SDK caches a bearer token in the temporary home. Cleanup is best effort. Use an ephemeral runner because a failed removal can leave the token accessible to the runner account.

Run `scripts/test` locally with Bash and a mock CLI. The smoke workflow runs the same offline checks and a composite dry run. A live Acquia pilot is still pending.

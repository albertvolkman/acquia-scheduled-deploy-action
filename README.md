# acquia-scheduled-deploy-action

Draft composite Action for switching a target environment to a Git reference or deploying code from one Acquia environment to another. It has not been tested against Acquia and does not create schedules or run Drupal cron.

The Action uses the contributed [Acquia CLI](https://github.com/acquia/cli), not a custom API client. On live runs it downloads the 4.4.0 PHAR and verifies its SHA-256 unless a preinstalled executable is supplied. It requires a Linux runner with Bash, curl, sha256sum and PHP compatible with Acquia CLI. Authentication state is isolated in a temporary home and removed on exit.

## Inputs

`operation`: `switch` or `deploy`. `target`: target Acquia environment ID or alias. For `switch`, supply `ref` (for example `branches/develop`). For `deploy`, supply `source`, the source Acquia environment ID.

`dry-run` defaults to `true`: validate inputs and stop without authentication or API requests. Set it to the string `false` only for an intentionally authorized live operation. Live runs require `api-key` and `api-secret`, passed from the caller's existing GitHub environment secrets. `cli-path` optionally selects a preinstalled Acquia CLI executable; its provenance and compatibility are the caller's responsibility.

A successful dry run validates input shape, not environment IDs, permissions, branch existence or the effect of a deployment. `--task-wait` is used for live operations so the CLI waits for the Acquia task.

## Example: dry-run switch

Replace the repository and commit placeholder with an accessible, reviewed Action revision. This example does not run on a schedule or need secrets.

```yaml
- uses: OWNER/REPO@COMMIT_SHA
  with:
    operation: switch
    target: YOUR_DEV_ENVIRONMENT_ID
    ref: branches/develop
    dry-run: 'true'
```

For a staging promotion, use a separate caller workflow with `operation: deploy`, its staging target and its develop `source`. Keep develop and staging schedules independently configured in their caller workflows; this Action does not schedule itself.

For an authorized live call, map the actual environment secret names to `api-key` and `api-secret` and set `dry-run: 'false'`. Do not assume an SSH deploy key is an Acquia API key and secret. Verify the IDs, ref, permissions and behavior with a controlled pilot before enabling any schedule. Use an appropriate GitHub environment and concurrency controls.

The first intended pilot is advocacysites. No site workflow, secret or Acquia schedule is changed by this repository. The personal repository is private; an organization repository may not be able to consume it directly. Confirm GitHub's private Action access rules and organization policy before use or transfer. Pin a reviewed commit rather than a moving branch.

Sources: [Acquia external CI/CD](https://docs.acquia.com/acquia-cloud-platform/configuring-external-cicd-cloud-platform) and [GitHub composite Actions](https://docs.github.com/en/actions/tutorials/creating-a-composite-action).

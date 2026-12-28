# Harden the shared Acquia action

Reference: `dr-finder` `ci/github-actions-build` at `ead2bbe640`. Use the exit trap
from `scripts/ci-push-artifact` and the offline stubs and counted checks from
`scripts/test-ci-deploy`. Keep the composite inputs and the order of operations.

1. Move the smoke cases into `scripts/test` first so each subsequent change can
   run them locally. Keep a composite dry run in smoke.yml. Check invalid inputs,
   missing credentials and both halves of a failed promotion. A successful switch
   stays in place if the deploy fails.
2. Pass the credentials to the CLI through its environment only. Skip
   `auth:login` and check every mock argument for the fake key and secret.
3. Make the exit trap best effort after removing the stored login. Reproduce
   a failed cleanup with a non-writable directory and confirm that the original
   success or failure survives.

## Authentication and cleanup

I inspected the source inside the pinned Acquia CLI 4.4.0 PHAR.
[CloudCredentials.php](https://github.com/acquia/cli/blob/4.4.0/src/CloudApi/CloudCredentials.php)
reads `ACLI_KEY` in `getCloudKey()` and `ACLI_SECRET` in `getCloudSecret()`
before consulting the datastore (PHAR lines 56–79).
[ClientService.php](https://github.com/acquia/cli/blob/4.4.0/src/CloudApi/ClientService.php)
accepts that pair, and [ConnectorFactory.php](https://github.com/acquia/cli/blob/4.4.0/src/CloudApi/ConnectorFactory.php)
passes it to the SDK. [AuthLoginCommand.php](https://github.com/acquia/cli/blob/4.4.0/src/Command/Auth/AuthLoginCommand.php)
writes the key and secret to the cloud datastore. Avoid that write entirely.

The bundled `vendor/typhonius/acquia-php-sdk-v2/src/Connector/Connector.php`
in `createRequest()` (PHAR lines 98–117) caches the OAuth token under
`$XDG_CACHE_HOME/acquia-php-sdk-v2`. Restrict file creation and remove this
cache before the general cleanup. If removal of the cache itself fails, a
runner process with the same UID or root can still read a residual token.
Use an ephemeral runner for live runs. A custom CLI must also be trusted
with the credential environment.

Run `scripts/test` and `actionlint .github/workflows/smoke.yml` after each
change. Use fake credentials only. Keep commits local and leave consumer pins alone.

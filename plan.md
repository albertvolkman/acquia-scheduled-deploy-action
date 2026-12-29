# Share the AMA Acquia pipeline

Start at the shared action's local a2f05d7. Keep the root composite and deploy.sh
for promotion. That preserves the root uses path at new pins and avoids a wrapper.
COE PR #753 stays pinned to c3dc56ba. Keep resolve, push, verify and build in
sibling directories. An organization transfer would change only the owner.

## Inspection and plan

I compared all five workflows and each of the five scripts by content at the
revisions below. Four push scripts are identical. Dr. Finder adds the best-effort
trap and disables Git GC and maintenance, the fix for Healthscience 49921582762.
Only COE uses variable host keys and a variable Git URL. The resolvers differ in
one branch and one tag pattern. Keep feature dispatch, tag handling, environments,
target serialization and checks of the source tip on retries.

1. Extract resolve and Dr. Finder push. Pass verified host keys and Git URL as
   variables and the SSH key as an environment secret. Exercise the actions with
   a local bare remote, stubbed GitHub API, competing writers and failed cleanup.
2. Combine the manifest checks with COE's local CSS/JS matcher, Dr. Finder's copy
   mode fallback and exact link checks, and the common scans. Keep checks that
   need site logic in the local verifier. Run both verifiers against each old
   build and mutate each tree separately. Use the checked-out source for the
   manifest and hook even after downloading an artifact.
3. Extract Composer, copies, executable modes and nested Git removal. Always set
   COMPOSER_EXIT_ON_PATCH_FAILURE=1, including COE. Preserve Dr. Finder's install
   options. Keep the exact npm commands and theme output handling in site hooks.
   Compare both Git trees from independent clean builds at the same SHA. Use
   Lando PHP 8.3 for Composer and the push script's forced add and Git settings.

Use scripts/test and actionlint for each change. Only the shared action gets
commits. The following migration instructions apply to future site PRs.

## Workflow ownership

Keep deploy.yml local for now. A cross-repo workflow_call **can** run the gated
push. The [called workflow runs in the caller's context](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations#github-context).
Put `environment: ${{ needs.resolve.outputs.environment }}` on the called push
job. The caller job cannot set environment or pass environment secrets through
workflow_call. The called job uses that environment's secrets, which take
precedence over identically named passed secrets. [GitHub environment secrets](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows#using-inputs-and-secrets-in-a-reusable-workflow).

Keep branch and tag filters, job permissions, approvals and the deployment queue
visible to each site's maintainers during cutover. If the job graph stays the
same after migration, a reusable workflow can own the three jobs. In either
case restrict the release environment to trusted refs and gate feature dispatch.
The sourced manifest and local scripts are executable site code. Scope the key
to push only, never to the manifest, Composer, theme or verification steps.

## Lockfile exploration

I ran npm ci in clean theme exports with the workflow Node major and lifecycle
policy. No lockfile was repaired. Preserve npm install for parity even where
ci succeeds. Dr. Finder already uses npm ci.

| Consumer | Theme directory | Node | Check | Lockfile result |
|---|---|---|---|---|
| advocacy-sites | `docroot/sites/end_overdose/themes/custom/end_overdose` | 22 | npm ci | pass |
| advocacy-sites | `docroot/sites/managed_care/themes/custom/managed_care` | 22 | npm ci | pass |
| advocacy-sites | `docroot/sites/scope_of_practice/themes/custom/scope_of_practice` | 22 | npm ci | pass |
| code-of-ethics | `docroot/themes/custom/ama_joe_theme/styleguide` | 20 | npm ci --ignore-scripts --no-audit | fails, Missing: ms@2.1.3 from lock file |
| code-of-ethics | `docroot/themes/custom/amacoe/styleguide` | 20 | npm ci --ignore-scripts --no-audit | fails, Missing: readable-stream@1.0.34 from lock file |
| healthscience | `docroot/sites/fip/themes/custom/fip` | 22 | npm ci | pass |
| ps2-sites | `docroot/sites/acph/themes/custom/acph` | 22 | npm ci | pass |
| ps2-sites | `docroot/sites/icph/themes/custom/icph` | 22 | npm ci | pass |
| ps2-sites | `docroot/themes/custom/ps2sites` | 22 | npm ci | pass |

## Proof

The baseline passed 20 checks. Phase 1 passed 112 checks and actionlint.
The first invalid-prefix assertion incorrectly expected success. The resolver
rejected it and the corrected test requires failure and an empty output file.
The shared push tests use local Git and a stub
GitHub API. They cover moved branch tips, immutable tags, moved sources, retry,
lost acknowledgements, races with late writers and forced cleanup failure after
a successful push. Removal of the private key precedes scratch repo removal.

The original and extracted resolvers returned identical outputs for 44 cases
per site (220 comparisons), including both manual dispatch and push with the
default and cutover prefixes. The first party scanner matches exact excluded
paths. A similarly named custom directory remains in scope.

### Artifact proof

Clean checkouts in a disposable directory ran the original build and verifier at
each recorded SHA. Composer ran through an isolated Lando PHP 8.3 appserver.
I compared sorted sets from the original sed commands with the shared COE matcher
on every real theme library, before applying skip entries. The old-minus-new
set was empty for each file. Numbers are old/new distinct declared paths.

| Export | Libraries by theme | Clean and restored | Mutations |
|---|---|---|---|
| advocacy-sites | end_overdose 20/20, managed_care 15/15, scope_of_practice 17/17 | pass | rejected 6/6 |
| code-of-ethics | ama_joe_theme 38/38, amacoe 7/7 | pass | rejected 6/6 |
| dr-finder | ama_dr_finder 9/9 | pass | rejected 6/6 |
| healthscience | fip 14/14 | pass | rejected 6/6 |
| ps2-sites | acph 1/1, icph 2/2, ps2sites 6/6 | pass | rejected 6/6 |

Each export lost a declared CSS or JS file, had its settings edited, received
a synthetic classic GitHub token and a nested .git, lost a required executable
bit and got a wrong symlink target. I checked the specific diagnostic, restored
the file and required success again. Advocacy, Healthscience and PS2 also rejected
edits to their copied sites.php and their first site's settings. COE tracks its
settings directly. Its Git comparison caught the edit. Dr. Finder uses the real
theme links and also rejected an edited robots suffix. The four copy-based sites
used a temporary declared link pointing to docroot for the broken-link case.
Dr. Finder declares the installed Drush proxy to exercise the executable check.
Use a trusted checkout at both verification passes. The local hook receives the
artifact path and SHA as arguments and runs from the checkout.

The shared verifier passed 183 offline checks including the earlier phases.
Actionlint passed on the shared workflow. The installed linter flags the five
existing concurrency queue settings in the example consumer workflows. Their
queue settings are preserved.

### Full builds and Git tree parity

For each ref I compared two independent clean exports at the same commit, at
the same absolute working path. I ran the site's original ci-build-artifact on
one and the shared build on the other. A Composer launcher passed the install
arguments to Lando's isolated PHP 8.3 appserver. Theme tools ran on the host
using the same Node version in each pair. The shared builds used the manifest
and theme hook below. I removed only the injected migration files before the
tree comparison, retaining all the original tracked scripts on both sides.
This measures builder parity on the same source, excluding future migration
edits. The original verifier accepted both builds. The shared verifier also
passed on each old and new tree.

I used a fresh scratch Git directory for each tree and the same Git settings
as push. From each export the comparison was:

```bash
scratch=$(mktemp -d)
git init --quiet --bare "$scratch"
git --git-dir="$scratch" config core.bare false
g() {
  git --git-dir="$scratch" --work-tree="$PWD" \
    -c core.excludesFile=/dev/null -c core.autocrlf=false -c core.fileMode=true -c core.symlinks=true \
    -c gc.auto=0 -c maintenance.auto=false "$@"
}
g add -A -f .
g write-tree
g ls-files -s -z > "$scratch/entries"
```

| Consumer | Original tree | Shared tree | Changed paths |
|---|---|---|---:|
| advocacy-sites | `016d0ad1ffdbe0fbaa95339f09e7f6e51c847e15` | `016d0ad1ffdbe0fbaa95339f09e7f6e51c847e15` | 0 |
| code-of-ethics | `d1b6ecef6b14e3cbe5b8159f60c0c4c530bb7431` | `b58731c630b0de7919c056b6890db9af81195561` | 9 |
| dr-finder | `f3c2622e4efdd2b9a3e6ee6ea8c1fc88d888468f` | `f3c2622e4efdd2b9a3e6ee6ea8c1fc88d888468f` | 0 |
| healthscience | `47009281c9c34bb183ec27586e1688a694865031` | `47009281c9c34bb183ec27586e1688a694865031` | 0 |
| ps2-sites | `4298dbbd67c86225d6ee6a978639806f786ce311` | `4298dbbd67c86225d6ee6a978639806f786ce311` | 0 |

I compared the complete path, mode and object tuples. No path was excluded
from these IDs to hide generated output. The following list covers all drift.

**code-of-ethics**

- `docroot/themes/custom/ama_joe_theme/js/app.js` — Two adjacent jPlayer and Popcorn adapter blocks swapped in the Gulp concatenation. Swapping them reproduced the entire body. The inline map has the same 61 source names and contents with reordered mappings.
- `docroot/themes/custom/ama_joe_theme/js/app.min.js` — The minified jPlayer and Popcorn adapter blocks exchanged order. Swapping those exact blocks with their separator reproduces the other file.
- `docroot/themes/custom/ama_joe_theme/styleguide/public/assets/js/app.js` — Two adjacent jPlayer and Popcorn adapter blocks swapped in the Gulp concatenation. Swapping them reproduced the entire body. The inline map has the same 61 source names and contents with reordered mappings.
- `docroot/themes/custom/ama_joe_theme/styleguide/public/assets/js/app.min.js` — The minified jPlayer and Popcorn adapter blocks exchanged order. Swapping those exact blocks with their separator reproduces the other file.
- `docroot/themes/custom/amacoe/css/styles.min.css` — The circles Sass mixin calls random(). Only stroke-dasharray numbers changed. Substituting that property alone made the files identical.
- `docroot/themes/custom/amacoe/css/styles.min.css.map` — The circles Sass mixin calls random(). Only stroke-dasharray numbers changed. Substituting that property alone made the files identical.
- `docroot/themes/custom/amacoe/styleguide/public/assets/css/styles.min.css` — The circles Sass mixin calls random(). Only stroke-dasharray numbers changed. Substituting that property alone made the files identical.
- `docroot/themes/custom/amacoe/styleguide/public/assets/css/styles.min.css.map` — The circles Sass mixin calls random(). Only stroke-dasharray numbers changed. Substituting that property alone made the files identical.
- `vendor/composer/include_paths.php` — Composer emitted the PEAR include entries in a different order. Sorting the lines gives an exact byte match.

COE uses the original site Gulp commands in both runs. Check audio playback in
staging before cutover because JavaScript evaluation order can matter. No
browser or Acquia connection was used for these comparisons.

### Validation record

Each implementation batch ran scripts/test and actionlint on the shared workflow.
The phase counts were 112, 183 and 190 passing, with no failures at commit.
The first Lando probe ran before tool installation finished. The original
scratch launcher also shadowed Composer on the appserver. Re-running all five
clean installs using Lando's absolute Composer executable resolved both issues.
A serial check also looked for Dr. Finder after a parallel worker had
already moved its clean clone. That duplicate stopped at the preflight check.
The completed parallel build and both its verification runs supplied its ID.
All five proposed deploy patches passed git apply --check at their recorded
refs. Each workflow references one resolve, one build, two verify and one push.
The input and resolve output names match the action metadata. Actionlint passed
on the five proposed workflows with only the inherited queue diagnostic filtered.
GitHub documents [queue max](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#jobsjob_idconcurrency).

## Migration checklist

Use a full reviewed commit in place of `SHARED_SHA`. These are proposed patches.
Every read-only source export was checked out from the local ref listed below.
- advocacy-sites — `origin/develop` at `7c5888da9711550ae022b421e663217991b2d8ed`
- code-of-ethics — `ci/github-actions-deploy (PR #753)` at `fef3b389a46daa21a6c756bca5667ba6f91a67f4`
- dr-finder — `ci/github-actions-build` at `ead2bbe640acf125685b5806e247eaef2076b12c`
- healthscience — `origin/develop` at `ca686ef46ec2db7564392f076ca26167da2e9f32`
- ps2-sites — `origin/develop` at `a15a106af3ea208decec31f92ed734b78ff22b62`

Run local bare-repository tests in the shared action. Retain queueing, the two
verification passes and the site’s workflow triggers. Replace `scripts/test-ci-deploy`
with shared tests plus a site CI check of its own hooks and built artifacts. Pin
all four actions to the same reviewed commit after publishing.

### advocacy-sites

- [ ] Move the workflow Git URL into ACQUIA_GIT_URL and the verified contents of .github/acquia_known_hosts into ACQUIA_KNOWN_HOSTS. Retire that file after cutover.
- [ ] Keep the environment key ACQUIA_DEPLOY_SSH_KEY. Check both environments and the shadow prefix before switching writers.
- [ ] Add the files below. Make scripts/ci-build-themes executable. Remove scripts/{ci-resolve-deploy,ci-push-artifact,ci-build-artifact,verify-artifact,test-ci-deploy}.

deploy.yml

```diff
--- a/.github/workflows/deploy.yml
+++ b/.github/workflows/deploy.yml
@@ -14,5 +14,2 @@

-env:
-  ACQUIA_GIT_URL: advocacysites@svn-45062.prod.hosting.acquia.com:advocacysites.git
-
 jobs:
@@ -27,15 +24,9 @@
     steps:
-      - name: Checkout
-        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7
-        with:
-          persist-credentials: false
-
       - name: Resolve deploy target
         id: resolve
-        env:
-          ARTIFACT_PREFIX: ${{ vars.ARTIFACT_PREFIX }}
-          EVENT_NAME: ${{ github.event_name }}
-          REF_NAME: ${{ github.ref_name }}
-          REF_TYPE: ${{ github.ref_type }}
-        run: scripts/ci-resolve-deploy
+        uses: albertvolkman/acquia-scheduled-deploy-action/resolve@SHARED_SHA
+        with:
+          release-branches: develop master
+          release-tag-regex: '^v[0-9]'
+          artifact-prefix: ${{ vars.ARTIFACT_PREFIX }}

@@ -67,5 +58,2 @@

-      - name: Test the deploy scripts
-        run: scripts/test-ci-deploy
-
       - name: Build
@@ -73,6 +61,6 @@
           COMPOSER_AUTH: '{"github-oauth":{"github.com":"${{ secrets.GITHUB_TOKEN }}"}}'
-        run: scripts/ci-build-artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/build@SHARED_SHA

       - name: Verify
-        run: scripts/verify-artifact . "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA

@@ -110,3 +98,3 @@

-      - name: Unpack and verify
+      - name: Unpack
         run: |
@@ -114,18 +102,16 @@
           tar -I zstd -xf "$RUNNER_TEMP/download/artifact.tar.zst" -C "$RUNNER_TEMP/artifact"
-          scripts/verify-artifact "$RUNNER_TEMP/artifact" "$GITHUB_SHA"

-      - name: Set up the Acquia deploy key
-        env:
-          ACQUIA_DEPLOY_SSH_KEY: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
-        run: |
-          umask 077
-          printf '%s\n' "$ACQUIA_DEPLOY_SSH_KEY" > "$RUNNER_TEMP/acquia_deploy_key"
+      - name: Verify unpacked artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact

       - name: Push to Acquia
-        env:
-          GH_TOKEN: ${{ github.token }}
-          GIT_SSH_COMMAND: ssh -i ${{ runner.temp }}/acquia_deploy_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=${{ github.workspace }}/.github/acquia_known_hosts
-          KIND: ${{ needs.resolve.outputs.kind }}
-          REF_NAME: ${{ github.ref_name }}
-          TARGET: ${{ needs.resolve.outputs.target }}
-        run: scripts/ci-push-artifact "$RUNNER_TEMP/artifact" "$KIND" "$TARGET" "$REF_NAME" "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/push@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact
+          kind: ${{ needs.resolve.outputs.kind }}
+          target: ${{ needs.resolve.outputs.target }}
+          git-url: ${{ vars.ACQUIA_GIT_URL }}
+          known-hosts: ${{ vars.ACQUIA_KNOWN_HOSTS }}
+          ssh-key: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
```

.github/acquia-artifact.sh

```bash
copies=(
  docroot/sites/sites.php=conf/pipelines/sites.php
  docroot/sites/rh/settings.php=conf/drupal/settings.rh.php
  docroot/sites/rh/settings.pipelines.php=conf/pipelines/settings.rh.pipelines.php
  docroot/sites/rh/services.yml=conf/drupal/services.rh.yml
  docroot/sites/rh/memcache.yml=conf/drupal/memcache.yml
  docroot/sites/end_overdose/settings.php=conf/drupal/settings.end_overdose.php
  docroot/sites/end_overdose/settings.pipelines.php=conf/pipelines/settings.end_overdose.pipelines.php
  docroot/sites/end_overdose/services.yml=conf/drupal/services.end_overdose.yml
  docroot/sites/end_overdose/memcache.yml=conf/drupal/memcache.yml
  docroot/sites/managed_care/settings.php=conf/drupal/settings.managed_care.php
  docroot/sites/managed_care/settings.pipelines.php=conf/pipelines/settings.managed_care.pipelines.php
  docroot/sites/managed_care/services.yml=conf/drupal/services.managed_care.yml
  docroot/sites/managed_care/memcache.yml=conf/drupal/memcache.yml
  docroot/sites/scope_of_practice/settings.php=conf/drupal/settings.scope_of_practice.php
  docroot/sites/scope_of_practice/settings.pipelines.php=conf/pipelines/settings.scope_of_practice.pipelines.php
  docroot/sites/scope_of_practice/services.yml=conf/drupal/services.scope_of_practice.yml
  docroot/sites/scope_of_practice/memcache.yml=conf/drupal/memcache.yml
)
required_files=(
  vendor/autoload.php
  docroot/core/lib/Drupal.php
  docroot/index.php
  docroot/autoload.php
)
executables=(vendor/acquia/cli/acli.phar)
htaccess_markers=(
  'RewriteEngine on'
  '=== For end-overdose-epidemic.org ==='
)
libraries=(
  docroot/sites/end_overdose/themes/custom/end_overdose/end_overdose.libraries.yml
  docroot/sites/managed_care/themes/custom/managed_care/managed_care.libraries.yml
  docroot/sites/scope_of_practice/themes/custom/scope_of_practice/scope_of_practice.libraries.yml
)
prune_extra=(
  docroot/sites/end_overdose/themes/custom/end_overdose/node_modules
  docroot/sites/managed_care/themes/custom/managed_care/node_modules
  docroot/sites/scope_of_practice/themes/custom/scope_of_practice/node_modules
)
```

scripts/ci-build-themes

```bash
#!/usr/bin/env bash
set -euo pipefail

for site in end_overdose managed_care scope_of_practice; do
  (cd "docroot/sites/$site/themes/custom/$site" && npm install && npm run prod)
done
```

### code-of-ethics

- [ ] Retain the existing Git URL and SSH host variables.
- [ ] Keep the environment key ACQUIA_DEPLOY_SSH_KEY. Check both environments and the shadow prefix before switching writers.
- [ ] Add the files below. Make scripts/ci-build-themes executable. Remove scripts/{ci-resolve-deploy,ci-push-artifact,ci-build-artifact,verify-artifact,test-ci-deploy}.

deploy.yml

```diff
--- a/.github/workflows/deploy.yml
+++ b/.github/workflows/deploy.yml
@@ -24,15 +24,9 @@
     steps:
-      - name: Checkout
-        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7
-        with:
-          persist-credentials: false
-
       - name: Resolve deploy target
         id: resolve
-        env:
-          ARTIFACT_PREFIX: ${{ vars.ARTIFACT_PREFIX }}
-          EVENT_NAME: ${{ github.event_name }}
-          REF_NAME: ${{ github.ref_name }}
-          REF_TYPE: ${{ github.ref_type }}
-        run: scripts/ci-resolve-deploy
+        uses: albertvolkman/acquia-scheduled-deploy-action/resolve@SHARED_SHA
+        with:
+          release-branches: develop main
+          release-tag-regex: '^v[0-9]'
+          artifact-prefix: ${{ vars.ARTIFACT_PREFIX }}

@@ -64,5 +58,2 @@

-      - name: Test the deploy scripts
-        run: scripts/test-ci-deploy
-
       - name: Build
@@ -70,6 +61,6 @@
           COMPOSER_AUTH: '{"github-oauth":{"github.com":"${{ secrets.GITHUB_TOKEN }}"}}'
-        run: scripts/ci-build-artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/build@SHARED_SHA

       - name: Verify
-        run: scripts/verify-artifact . "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA

@@ -107,3 +98,3 @@

-      - name: Unpack and verify
+      - name: Unpack
         run: |
@@ -111,23 +102,16 @@
           tar -I zstd -xf "$RUNNER_TEMP/download/artifact.tar.zst" -C "$RUNNER_TEMP/artifact"
-          scripts/verify-artifact "$RUNNER_TEMP/artifact" "$GITHUB_SHA"

-      - name: Set up the Acquia deploy key
-        env:
-          ACQUIA_KNOWN_HOSTS: ${{ vars.ACQUIA_KNOWN_HOSTS }}
-          ACQUIA_DEPLOY_SSH_KEY: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
-        run: |
-          : "${ACQUIA_KNOWN_HOSTS:?Set ACQUIA_KNOWN_HOSTS to the verified Acquia SSH host keys}"
-          : "${ACQUIA_DEPLOY_SSH_KEY:?Set the ACQUIA_DEPLOY_SSH_KEY environment secret}"
-          umask 077
-          printf '%s\n' "$ACQUIA_KNOWN_HOSTS" > "$RUNNER_TEMP/acquia_known_hosts"
-          printf '%s\n' "$ACQUIA_DEPLOY_SSH_KEY" > "$RUNNER_TEMP/acquia_deploy_key"
+      - name: Verify unpacked artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact

       - name: Push to Acquia
-        env:
-          ACQUIA_GIT_URL: ${{ vars.ACQUIA_GIT_URL }}
-          GH_TOKEN: ${{ github.token }}
-          GIT_SSH_COMMAND: ssh -i ${{ runner.temp }}/acquia_deploy_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=${{ runner.temp }}/acquia_known_hosts
-          KIND: ${{ needs.resolve.outputs.kind }}
-          REF_NAME: ${{ github.ref_name }}
-          TARGET: ${{ needs.resolve.outputs.target }}
-        run: scripts/ci-push-artifact "$RUNNER_TEMP/artifact" "$KIND" "$TARGET" "$REF_NAME" "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/push@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact
+          kind: ${{ needs.resolve.outputs.kind }}
+          target: ${{ needs.resolve.outputs.target }}
+          git-url: ${{ vars.ACQUIA_GIT_URL }}
+          known-hosts: ${{ vars.ACQUIA_KNOWN_HOSTS }}
+          ssh-key: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
```

.github/acquia-artifact.sh

```bash
required_files=(
  vendor/autoload.php
  docroot/core/lib/Drupal.php
  docroot/sites/sites.php
  docroot/sites/amacoedb/settings.php
  docroot/sites/joedb/settings.php
)
executables=(vendor/acquia/cli/acli.phar)
libraries=(
  docroot/themes/custom/ama_joe_theme/ama_joe_theme.libraries.yml
  docroot/themes/custom/amacoe/amacoe.libraries.yml
)
asset_skip=(docroot/themes/custom/ama_joe_theme/css/style.min.css)
prune_extra=(
  docroot/themes/custom/ama_joe_theme/styleguide/node_modules
  docroot/themes/custom/amacoe/styleguide/node_modules
)
```

scripts/ci-build-themes

```bash
#!/usr/bin/env bash
set -euo pipefail

build_theme() {
  local theme="docroot/themes/custom/$1" dir
  shift
  (
    cd "$theme/styleguide"
    # Both lockfiles lack transitive dependencies. Skip unused browser and native installers.
    npm install --ignore-scripts --no-audit
    node_modules/.bin/gulp production-deploy
    git restore -- package-lock.json
  )
  for dir in "$@"; do
    cp -R "$theme/styleguide/public/assets/$dir" "$theme/$dir"
  done
}

build_theme amacoe css fonts icons images js twig
build_theme ama_joe_theme css icons images js

# JOE's Gulp task copies only JavaScript from the vendor tree and skips audio.
joe=docroot/themes/custom/ama_joe_theme
cp -R "$joe/styleguide/source/assets/audio" "$joe/audio"
cp "$joe/styleguide/source/assets/js/vendor/fullpage.js/dist/fullpage.css" "$joe/js/vendor/fullpage.js/dist/"
```

scripts/verify-artifact.local

```bash
#!/usr/bin/env bash
set -euo pipefail

tree=$1
sha=$2
fail() { echo "$*" >&2; exit 1; }
for name in amacoe ama_joe_theme; do
  theme="$tree/docroot/themes/custom/$name"
  for dir in css js images; do
    [ -n "$(ls -A "$theme/$dir" 2>/dev/null)" ] || fail "empty theme assets: $dir"
  done
done
```

### dr-finder

- [ ] Move the workflow Git URL into ACQUIA_GIT_URL and the verified contents of .github/acquia_known_hosts into ACQUIA_KNOWN_HOSTS. Retire that file after cutover.
- [ ] Keep the environment key ACQUIA_DEPLOY_SSH_KEY. Check both environments and the shadow prefix before switching writers.
- [ ] Add the files below. Make scripts/ci-build-themes executable. Remove scripts/{ci-resolve-deploy,ci-push-artifact,ci-build-artifact,verify-artifact,test-ci-deploy}.

deploy.yml

```diff
--- a/.github/workflows/deploy.yml
+++ b/.github/workflows/deploy.yml
@@ -14,5 +14,2 @@

-env:
-  ACQUIA_GIT_URL: drfinder@svn-37631.prod.hosting.acquia.com:drfinder.git
-
 jobs:
@@ -27,15 +24,9 @@
     steps:
-      - name: Checkout
-        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7
-        with:
-          persist-credentials: false
-
       - name: Resolve deploy target
         id: resolve
-        env:
-          ARTIFACT_PREFIX: ${{ vars.ARTIFACT_PREFIX }}
-          EVENT_NAME: ${{ github.event_name }}
-          REF_NAME: ${{ github.ref_name }}
-          REF_TYPE: ${{ github.ref_type }}
-        run: scripts/ci-resolve-deploy
+        uses: albertvolkman/acquia-scheduled-deploy-action/resolve@SHARED_SHA
+        with:
+          release-branches: develop main
+          release-tag-regex: '^[0-9]+\.[0-9]'
+          artifact-prefix: ${{ vars.ARTIFACT_PREFIX }}

@@ -67,5 +58,2 @@

-      - name: Test the deploy scripts
-        run: scripts/test-ci-deploy
-
       - name: Build
@@ -73,6 +61,8 @@
           COMPOSER_AUTH: '{"github-oauth":{"github.com":"${{ secrets.GITHUB_TOKEN }}"}}'
-        run: scripts/ci-build-artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/build@SHARED_SHA
+        with:
+          composer-flags: --optimize-autoloader --no-interaction --prefer-dist

       - name: Verify
-        run: scripts/verify-artifact . "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA

@@ -110,3 +100,3 @@

-      - name: Unpack and verify
+      - name: Unpack
         run: |
@@ -114,18 +104,16 @@
           tar -I zstd -xf "$RUNNER_TEMP/download/artifact.tar.zst" -C "$RUNNER_TEMP/artifact"
-          scripts/verify-artifact "$RUNNER_TEMP/artifact" "$GITHUB_SHA"

-      - name: Set up the Acquia deploy key
-        env:
-          ACQUIA_DEPLOY_SSH_KEY: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
-        run: |
-          umask 077
-          printf '%s\n' "$ACQUIA_DEPLOY_SSH_KEY" > "$RUNNER_TEMP/acquia_deploy_key"
+      - name: Verify unpacked artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact

       - name: Push to Acquia
-        env:
-          GH_TOKEN: ${{ github.token }}
-          GIT_SSH_COMMAND: ssh -i ${{ runner.temp }}/acquia_deploy_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=${{ github.workspace }}/.github/acquia_known_hosts
-          KIND: ${{ needs.resolve.outputs.kind }}
-          REF_NAME: ${{ github.ref_name }}
-          TARGET: ${{ needs.resolve.outputs.target }}
-        run: scripts/ci-push-artifact "$RUNNER_TEMP/artifact" "$KIND" "$TARGET" "$REF_NAME" "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/push@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact
+          kind: ${{ needs.resolve.outputs.kind }}
+          target: ${{ needs.resolve.outputs.target }}
+          git-url: ${{ vars.ACQUIA_GIT_URL }}
+          known-hosts: ${{ vars.ACQUIA_KNOWN_HOSTS }}
+          ssh-key: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
```

.github/acquia-artifact.sh

```bash
copies=(docroot/sites/default/settings.acquia-pipelines.php=config/pipelines/settings.acquia-pipelines.php)
required_files=(
  vendor/autoload.php
  docroot/core/lib/Drupal.php
  docroot/index.php
  docroot/autoload.php
)
executables=(vendor/bin/drush)
htaccess_markers=('RewriteEngine on')
links=(
  docroot/themes/custom/ama_dr_finder/css=styleguide/public/assets/css
  docroot/themes/custom/ama_dr_finder/icons=styleguide/public/assets/icons
  docroot/themes/custom/ama_dr_finder/fonts=styleguide/public/assets/fonts
  docroot/themes/custom/ama_dr_finder/images=styleguide/public/assets/images
  docroot/themes/custom/ama_dr_finder/js=styleguide/public/assets/js
  docroot/themes/custom/ama_dr_finder/twig=styleguide/public/assets/twig
)
libraries=(docroot/themes/custom/ama_dr_finder/ama_dr_finder.libraries.yml)
prune_extra=(docroot/themes/custom/ama_dr_finder/styleguide/node_modules)
```

scripts/ci-build-themes

```bash
#!/usr/bin/env bash
set -euo pipefail

theme=docroot/themes/custom/ama_dr_finder
(cd "$theme/styleguide" && npm ci && npx gulp production-deploy)
for dir in css icons fonts images js twig; do
  ln -sfn "styleguide/public/assets/$dir" "$theme/$dir"
done
```

scripts/verify-artifact.local

```bash
#!/usr/bin/env bash
set -euo pipefail

tree=$1
sha=$2
fail() { echo "$*" >&2; exit 1; }
append=$(git show "$sha:assets/robots-append.txt")
robots=$(cat "$tree/docroot/robots.txt" 2>/dev/null || true)
[ -n "$append" ] && [ "${robots%"$append"}" != "$robots" ] || fail "docroot/robots.txt does not end with assets/robots-append.txt"
theme="$tree/docroot/themes/custom/ama_dr_finder"
[ -n "$(find "$theme/styleguide/public/assets/twig/" -name '*.twig' -print -quit 2>/dev/null)" ] || fail "no styleguide twig templates were built"
```

### healthscience

- [ ] Move the workflow Git URL into ACQUIA_GIT_URL and the verified contents of .github/acquia_known_hosts into ACQUIA_KNOWN_HOSTS. Retire that file after cutover.
- [ ] Keep the environment key ACQUIA_DEPLOY_SSH_KEY. Check both environments and the shadow prefix before switching writers.
- [ ] Add the files below. Make scripts/ci-build-themes executable. Remove scripts/{ci-resolve-deploy,ci-push-artifact,ci-build-artifact,verify-artifact,test-ci-deploy}.

deploy.yml

```diff
--- a/.github/workflows/deploy.yml
+++ b/.github/workflows/deploy.yml
@@ -14,5 +14,2 @@

-env:
-  ACQUIA_GIT_URL: healthscience@svn-45062.prod.hosting.acquia.com:healthscience.git
-
 jobs:
@@ -27,15 +24,9 @@
     steps:
-      - name: Checkout
-        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7
-        with:
-          persist-credentials: false
-
       - name: Resolve deploy target
         id: resolve
-        env:
-          ARTIFACT_PREFIX: ${{ vars.ARTIFACT_PREFIX }}
-          EVENT_NAME: ${{ github.event_name }}
-          REF_NAME: ${{ github.ref_name }}
-          REF_TYPE: ${{ github.ref_type }}
-        run: scripts/ci-resolve-deploy
+        uses: albertvolkman/acquia-scheduled-deploy-action/resolve@SHARED_SHA
+        with:
+          release-branches: develop main
+          release-tag-regex: '^v[0-9]'
+          artifact-prefix: ${{ vars.ARTIFACT_PREFIX }}

@@ -67,5 +58,2 @@

-      - name: Test the deploy scripts
-        run: scripts/test-ci-deploy
-
       - name: Build
@@ -73,6 +61,6 @@
           COMPOSER_AUTH: '{"github-oauth":{"github.com":"${{ secrets.GITHUB_TOKEN }}"}}'
-        run: scripts/ci-build-artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/build@SHARED_SHA

       - name: Verify
-        run: scripts/verify-artifact . "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA

@@ -110,3 +98,3 @@

-      - name: Unpack and verify
+      - name: Unpack
         run: |
@@ -114,18 +102,16 @@
           tar -I zstd -xf "$RUNNER_TEMP/download/artifact.tar.zst" -C "$RUNNER_TEMP/artifact"
-          scripts/verify-artifact "$RUNNER_TEMP/artifact" "$GITHUB_SHA"

-      - name: Set up the Acquia deploy key
-        env:
-          ACQUIA_DEPLOY_SSH_KEY: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
-        run: |
-          umask 077
-          printf '%s\n' "$ACQUIA_DEPLOY_SSH_KEY" > "$RUNNER_TEMP/acquia_deploy_key"
+      - name: Verify unpacked artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact

       - name: Push to Acquia
-        env:
-          GH_TOKEN: ${{ github.token }}
-          GIT_SSH_COMMAND: ssh -i ${{ runner.temp }}/acquia_deploy_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=${{ github.workspace }}/.github/acquia_known_hosts
-          KIND: ${{ needs.resolve.outputs.kind }}
-          REF_NAME: ${{ github.ref_name }}
-          TARGET: ${{ needs.resolve.outputs.target }}
-        run: scripts/ci-push-artifact "$RUNNER_TEMP/artifact" "$KIND" "$TARGET" "$REF_NAME" "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/push@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact
+          kind: ${{ needs.resolve.outputs.kind }}
+          target: ${{ needs.resolve.outputs.target }}
+          git-url: ${{ vars.ACQUIA_GIT_URL }}
+          known-hosts: ${{ vars.ACQUIA_KNOWN_HOSTS }}
+          ssh-key: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
```

.github/acquia-artifact.sh

```bash
copies=(
  docroot/sites/sites.php=conf/pipelines/sites.php
  docroot/sites/fip/settings.php=conf/drupal/settings.fip.php
  docroot/sites/fip/settings.pipelines.php=conf/pipelines/settings.fip.pipelines.php
  docroot/sites/fip/services.yml=conf/drupal/services.fip.yml
  docroot/sites/fip/memcache.yml=conf/drupal/memcache.yml
)
required_files=(
  vendor/autoload.php
  docroot/core/lib/Drupal.php
  docroot/index.php
  docroot/autoload.php
)
executables=(vendor/acquia/cli/acli.phar)
htaccess_markers=(
  'RewriteEngine on'
  '=== For firearminjuryprevention.org ==='
)
libraries=(docroot/sites/fip/themes/custom/fip/fip.libraries.yml)
prune_extra=(docroot/sites/fip/themes/custom/fip/node_modules)
```

scripts/ci-build-themes

```bash
#!/usr/bin/env bash
set -euo pipefail

for site in fip; do
  (cd "docroot/sites/$site/themes/custom/$site" && npm install && npm run prod)
done
```

### ps2-sites

- [ ] Move the workflow Git URL into ACQUIA_GIT_URL and the verified contents of .github/acquia_known_hosts into ACQUIA_KNOWN_HOSTS. Retire that file after cutover.
- [ ] Keep the environment key ACQUIA_DEPLOY_SSH_KEY. Check both environments and the shadow prefix before switching writers.
- [ ] Add the files below. Make scripts/ci-build-themes executable. Remove scripts/{ci-resolve-deploy,ci-push-artifact,ci-build-artifact,verify-artifact,test-ci-deploy}.

deploy.yml

```diff
--- a/.github/workflows/deploy.yml
+++ b/.github/workflows/deploy.yml
@@ -14,5 +14,2 @@

-env:
-  ACQUIA_GIT_URL: ps2sites@svn-45062.prod.hosting.acquia.com:ps2sites.git
-
 jobs:
@@ -27,15 +24,9 @@
     steps:
-      - name: Checkout
-        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7
-        with:
-          persist-credentials: false
-
       - name: Resolve deploy target
         id: resolve
-        env:
-          ARTIFACT_PREFIX: ${{ vars.ARTIFACT_PREFIX }}
-          EVENT_NAME: ${{ github.event_name }}
-          REF_NAME: ${{ github.ref_name }}
-          REF_TYPE: ${{ github.ref_type }}
-        run: scripts/ci-resolve-deploy
+        uses: albertvolkman/acquia-scheduled-deploy-action/resolve@SHARED_SHA
+        with:
+          release-branches: develop master
+          release-tag-regex: '^v[0-9]'
+          artifact-prefix: ${{ vars.ARTIFACT_PREFIX }}

@@ -67,5 +58,2 @@

-      - name: Test the deploy scripts
-        run: scripts/test-ci-deploy
-
       - name: Build
@@ -73,6 +61,6 @@
           COMPOSER_AUTH: '{"github-oauth":{"github.com":"${{ secrets.GITHUB_TOKEN }}"}}'
-        run: scripts/ci-build-artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/build@SHARED_SHA

       - name: Verify
-        run: scripts/verify-artifact . "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA

@@ -110,3 +98,3 @@

-      - name: Unpack and verify
+      - name: Unpack
         run: |
@@ -114,18 +102,16 @@
           tar -I zstd -xf "$RUNNER_TEMP/download/artifact.tar.zst" -C "$RUNNER_TEMP/artifact"
-          scripts/verify-artifact "$RUNNER_TEMP/artifact" "$GITHUB_SHA"

-      - name: Set up the Acquia deploy key
-        env:
-          ACQUIA_DEPLOY_SSH_KEY: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
-        run: |
-          umask 077
-          printf '%s\n' "$ACQUIA_DEPLOY_SSH_KEY" > "$RUNNER_TEMP/acquia_deploy_key"
+      - name: Verify unpacked artifact
+        uses: albertvolkman/acquia-scheduled-deploy-action/verify@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact

       - name: Push to Acquia
-        env:
-          GH_TOKEN: ${{ github.token }}
-          GIT_SSH_COMMAND: ssh -i ${{ runner.temp }}/acquia_deploy_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=${{ github.workspace }}/.github/acquia_known_hosts
-          KIND: ${{ needs.resolve.outputs.kind }}
-          REF_NAME: ${{ github.ref_name }}
-          TARGET: ${{ needs.resolve.outputs.target }}
-        run: scripts/ci-push-artifact "$RUNNER_TEMP/artifact" "$KIND" "$TARGET" "$REF_NAME" "$GITHUB_SHA"
+        uses: albertvolkman/acquia-scheduled-deploy-action/push@SHARED_SHA
+        with:
+          tree: ${{ runner.temp }}/artifact
+          kind: ${{ needs.resolve.outputs.kind }}
+          target: ${{ needs.resolve.outputs.target }}
+          git-url: ${{ vars.ACQUIA_GIT_URL }}
+          known-hosts: ${{ vars.ACQUIA_KNOWN_HOSTS }}
+          ssh-key: ${{ secrets.ACQUIA_DEPLOY_SSH_KEY }}
```

.github/acquia-artifact.sh

```bash
copies=(
  docroot/sites/sites.php=conf/pipelines/sites.php
  docroot/sites/ps2sites/settings.php=conf/drupal/settings.ps2sites.php
  docroot/sites/ps2sites/settings.pipelines.php=conf/pipelines/settings.ps2sites.pipelines.php
  docroot/sites/ps2sites/services.yml=conf/drupal/services.ps2sites.yml
  docroot/sites/ps2sites/memcache.yml=conf/drupal/memcache.yml
  docroot/sites/acph/settings.php=conf/drupal/settings.acph.php
  docroot/sites/acph/settings.pipelines.php=conf/pipelines/settings.acph.pipelines.php
  docroot/sites/acph/services.yml=conf/drupal/services.acph.yml
  docroot/sites/acph/memcache.yml=conf/drupal/memcache.yml
  docroot/sites/icph/settings.php=conf/drupal/settings.icph.php
  docroot/sites/icph/settings.pipelines.php=conf/pipelines/settings.icph.pipelines.php
  docroot/sites/icph/services.yml=conf/drupal/services.icph.yml
  docroot/sites/icph/memcache.yml=conf/drupal/memcache.yml
)
required_files=(
  vendor/autoload.php
  docroot/core/lib/Drupal.php
  docroot/index.php
  docroot/autoload.php
)
executables=(vendor/acquia/cli/acli.phar)
htaccess_markers=(
  'RewriteEngine on'
  'Redirects for Multisite Domains to www + https'
)
libraries=(
  docroot/sites/acph/themes/custom/acph/acph.libraries.yml
  docroot/sites/icph/themes/custom/icph/icph.libraries.yml
  docroot/themes/custom/ps2sites/ps2sites.libraries.yml
)
prune_extra=(
  docroot/sites/acph/themes/custom/acph/node_modules
  docroot/sites/icph/themes/custom/icph/node_modules
  docroot/themes/custom/ps2sites/node_modules
)
```

scripts/ci-build-themes

```bash
#!/usr/bin/env bash
set -euo pipefail

for site in ps2sites acph icph; do
  theme="docroot/sites/$site/themes/custom/$site"
  [ "$site" != ps2sites ] || theme=docroot/themes/custom/ps2sites
  (cd "$theme" && npm install && npm run prod)
done
```

## Sharded Behat with a cached database

Add a separate workflow_call entry point for trusted pushes and scheduled/manual database maintenance. Keep the existing synthetic-site workflow and its read-only permission contract. Reuse the caller's Lando setup action and its Drupal database scripts; provide a small site hook for building the base and one for compiling test themes. Share fixture selection, per-shard restoration and retries, JUnit timing feedback and default-branch cache pruning. Keep the existing daily database and timing cache keys so AMA can migrate without discarding a usable base.

Verify balanced coverage of AMA's feature files, scenario fallback, paths with spaces, non-empty shards, partial timing reports, retry bounds, warm/cold database routing and the scheduled/manual maintenance paths. Exercise the workflow with synthetic fixtures; publication and a real AMA caller run are separate from this shared-repository change.

Local verification used the 90 feature files at AMA develop 4a7858ec and four JUnit artifacts from AMA run 52390773687. Both plans assigned every file once across four non-empty shards. The timing reader reproduced every duration reported by AMA's existing aggregator (82 features). The workflow's shard and timing conditions passed 80 success, skip, failure and cancellation combinations using GitHub's expression evaluator. Synthetic tests cover missing and corrupt reports, retry scope and persistent failures, absent snapshots, matched daily keys, maintenance triggers and scoped pruning. No production-derived fixture or Acquia credential was used for these checks.

## Shared sharded Lando setup and cold-build diagnostics

Move the hosted-runner preparation used by AMA into a shared composite. Keep the sharded Lando binary at 3.26.7 and the single-job workflow at 3.26.9. Preserve AMA's service image, Composer and Lando/orchestrator caches, CA trust and build-lock retries. Validate the cached or downloaded binary against the release checksum. Keep the generated Lando configuration and Drupal content import site-owned. Make the database sync step separately selectable with its own 50-minute budget inside the 60-minute job. Print the MySQL settings before sync and the ten slowest measured features after JUnit aggregation. Test diagnostics, cache and retry behavior with synthetic inputs, lint the workflows and run the existing suites before committing.

On 2026-12-29, all 190 shared checks, the ten sharding tests, the reusable workflow contract, actionlint and ShellCheck passed locally. An offline Ubuntu 22.04 container exercised the official Linux binary on install, cache hit, damaged cache and checksum mismatch. With AMA's generator and dummy inputs, the resulting config had mode 0600, replaced a symlink without modifying its target, and survived a failed regeneration. A hosted cold build, warm push and scheduled run remain to be verified in AMA.

## Native Behat for synthetic multisite fixtures

Add optional artifact-backed Behat profiles to deployment. Checksum the verified archive in each test shard, serve a disposable copy through Apache with PHP 8.3 and a loopback MySQL service, and gate the original archive's SSH push on all shards. Grant test jobs read-only permissions and no deployment environment. Preserve the existing snapshot workflow's pinned runtime. The synthetic workflow contract changes in v2.0.0. Prove optional/test-only gates, retry and profile behavior, integrity, and both real COE site logins on the PR.

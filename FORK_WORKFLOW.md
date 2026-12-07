# Fork workflow — ThetaHub app

This repository is a fork of [`moodlehq/moodleapp`](https://github.com/moodlehq/moodleapp).
`latest` is the integration branch: it contains Moodle's latest stable code plus all ThetaHub customisations.
Upstream updates are merged into `latest` regularly.

```
moodlehq/moodleapp:latest ──merge──► sosordevops/thetahub-app:latest ◄──PR── CU-<taskId>-<slug>
```

## Branch model

| Branch | Purpose |
| --- | --- |
| `origin/latest` | Integration branch. All task PRs target it. |
| `upstream/latest` | Read-only reference to Moodle's latest stable release. Never push here. |
| `main` | Unused. Do not merge it. |
| `CU-<taskId>-<slug>` | One ClickUp task. Always created from `latest`. |

## One-time setup

Run this in your working clone (`C:\Users\Ale\Documents\moodleapp`):

```bash
git remote add upstream https://github.com/moodlehq/moodleapp.git   # skip if it already exists
git fetch origin --prune
git fetch upstream --prune
git config rerere.enabled true
git config core.hooksPath .githooks        # enables the local attribution guard
```

Optional but recommended: make `latest` the fork's default branch.

```bash
gh api -X PATCH repos/sosordevops/thetahub-app -f default_branch=latest
```

Expected remotes:

```text
origin    https://github.com/sosordevops/thetahub-app.git   (push)
upstream  https://github.com/moodlehq/moodleapp.git          (read-only)
```

## Sync upstream updates into `latest`

Do this before starting a new task and at least once a week.

```bash
git fetch origin --prune
git fetch upstream --prune
git switch latest
git pull --ff-only origin latest

git tag pre-sync-YYYY-MM-DD          # optional rollback point
git merge --no-ff upstream/latest

# Resolve conflicts, then verify:
npm ci                               # if package.json / package-lock.json changed
npm run lint
npm run build

git push origin latest
git push origin pre-sync-YYYY-MM-DD
```

If you want a review step, do the same merge on a temporary branch
(`chore/sync-upstream-YYYY-MM-DD`), open a PR into `latest`, and merge it with a
**merge commit** (do not squash a sync PR).

### package-lock.json conflicts

Resolve `package.json` first, then take upstream's lockfile and regenerate:

```bash
git checkout --theirs package-lock.json    # during a merge, "theirs" is upstream/latest
npm install --package-lock-only
npm ci
```

## Start a ClickUp task

```bash
git switch latest
git pull --ff-only origin latest

git switch -c CU-<taskId>-<slug>

# ... do the work ...
git add -A
git commit -m "CU-<taskId> Short description"

git push -u origin CU-<taskId>-<slug>
```

Open the PR **inside the fork**, targeting `latest`:

```bash
gh pr create \
  --repo sosordevops/thetahub-app \
  --base latest \
  --head CU-<taskId>-<slug> \
  --title "CU-<taskId> Short description" \
  --body "ClickUp: <link>"
```

The equivalent direct URL is:

```text
https://github.com/sosordevops/thetahub-app/compare/latest...CU-<taskId>-<slug>
```

### Important: never target the upstream repository

GitHub's green "Compare & pull request" banner on a fork defaults to
`moodlehq/moodleapp`. Always use the `gh` command above (or the direct URL), and
check that the PR page shows:

- **base repository**: `sosordevops/thetahub-app`
- **base branch**: `latest`
- **head repository**: `sosordevops/thetahub-app`

### Merge the PR

Feature PRs are squash-merged, so each ClickUp task becomes one commit on `latest`:

```bash
gh pr merge <number> --repo sosordevops/thetahub-app --squash --delete-branch

git switch latest
git pull --ff-only origin latest
git branch -d CU-<taskId>-<slug>
```

The squash commit message defaults to the PR title, so always keep the
`CU-<taskId>` prefix in the title.

## If upstream moves while a PR is open

```bash
git fetch upstream
git switch latest
git pull --ff-only origin latest
git merge --no-ff upstream/latest
git push origin latest

git switch CU-<taskId>-<slug>
git rebase latest
git push --force-with-lease
```

Only rebase and force-push your own task branch. Never rebase `latest`.

## Conflict policy

Files that conflict most often:

- `config.xml`
- `moodle.config.json`
- `package.json`, `package-lock.json`
- `src/core/features/settings/pages/general/general.html`
- login pages and theme SCSS

Rules:

1. Keep the ThetaHub values in config files; take upstream logic everywhere else.
2. Prefer configuration options over edits to core files. For example,
   `forceColorScheme` in `moodle.config.json` hides the colour-scheme selector
   without editing a template.
3. Keep unrelated changes (platform upgrades, Cordova reordering, Windows build
   fixes) in separate commits or PRs.
4. Keep a list of every intentional customisation in this file or in a dedicated
   `CUSTOMIZATIONS.md`; it makes conflict resolution much faster.
5. Sync often: small merges produce small conflicts.

## Version and release checklist

Bump all of these in one commit:

- `config.xml`: `version`, `ios-CFBundleVersion`, `versionCode`,
  `android-versionCode`, iOS `CFBundleShortVersionString`
- `moodle.config.json`: `versionname`, `versioncode`
- `package.json`: `version`

Android `versionCode` must increase for every Play Store upload. Tag releases:

```bash
git tag v<version>-theta.<build>
git push origin v<version>-theta.<build>
```

## Upstream branch choice

- `upstream/latest` — latest stable release line (currently Moodle 5.2.1). Use this.
- `upstream/v5.2.x` — patch-only line if you want to stay on 5.2 for a while.
- `upstream/main` — Moodle's development line. Do not merge it.

When Moodle promotes a new major version to `latest`, do the sync in a dedicated
branch, test both sites and the native builds, then merge.

Do not use GitHub's "Sync fork" button after the fork has custom commits; it can
offer to discard them. Use the commands in this document instead.

## Push notifications / AirNotifier (not configured yet)

Push notifications require additional setup:

- `moodle.config.json` → `app_id` must match an app registered in AirNotifier.
  It is currently set to `com.sosor.thetaapp`.
- `google-services.json` and `GoogleService-Info.plist` are still placeholder
  templates with empty keys. Replace them with the real Firebase configuration.
- `moodle.config.json` → `appstores` still points to the official Moodle app.
  Update the Android/iOS store IDs once the ThetaHub app is published.

Until AirNotifier is configured, push notifications will not work.

## AI attribution guard

This repository rejects AI attribution text in commits, branches, pull request
text and comments.

- `scripts/check-ai-attribution.sh` contains the patterns and the checking logic.
- `.githooks/pre-commit` scans staged changes.
- `.githooks/commit-msg` scans the commit message.
- `.github/workflows/no-ai-attribution.yml` fails PR checks when attribution is
  found in the PR title/body, commits, diff, comments or reviews.

Enable the local hooks in every clone:

```bash
git config core.hooksPath .githooks
```

Notes:

- Git hooks can be bypassed with `--no-verify`; the CI check is the backstop.
- GitHub cannot prevent a comment from being posted, but the check fails until
  the offending text is removed.
- The hook failure message lists the matching lines. Remove them and retry.

## Fork-specific divergences (check these during upstream merges)

- `moodle.config.json`: language list trimmed to `de`, `el`, `en`, `es`, `fr`,
  `it`, `ja`, `ko`, `ru`, `zh-cn`.
- `src/core/pipes/tests/bytes-to-size.pipe.test.ts`: asserts the French unit
  (`octets`) instead of Afrikaans, because Afrikaans is not in the enabled list.
- `.github/workflows/testing.yml`: `npx gulp` backported from upstream `main`
  (the `latest` line still uses the bare command).
- `config.xml`, `moodle.config.json`, branding assets, login pages and theme SCSS:
  ThetaHub customisation.
- Attribution guard: `CLAUDE.md`, `scripts/check-ai-attribution.sh`, `.githooks/`,
  `.github/workflows/no-ai-attribution.yml`.
- `package.json` and `cordova-plugin-moodleapp/package.json`: `cordova-android`
  15.1.0 and Windows script fixes (verify during upstream upgrades).

## Troubleshooting

- **PR was created in `moodlehq/moodleapp`**: close it and recreate it with
  `gh pr create --repo sosordevops/thetahub-app --base latest ...` (or the direct
  compare URL above).
- **Hooks not running**: `git config --get core.hooksPath` must print `.githooks`.
- **Stale branches**: `git fetch --prune` after every merge.
- **Wrong clone**: use `C:\Users\Ale\Documents\moodleapp` as the single working
  clone; the old `Documents/thetahub-app` clone contains a stale branch.

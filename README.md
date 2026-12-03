# LiftLog

A personal, offline-first strength-training tracker for Android: logging,
routines, an exercise library, stats, records, measurements and guided
progression. No accounts, no social feed, no paywall.

Built with Flutter, Riverpod, go_router and Drift. The full plan and
milestones are in [docs/PLAN.md](docs/PLAN.md).

## Status

M0 (skeleton and CI) is done: the app opens with five empty tabs.

## Project layout

```
lib/
  core/        theme, router
  data/        Drift database and repositories (M1)
  domain/      pure Dart business logic, unit-tested
  features/    one folder per tab
test/          unit and widget tests
.github/workflows/
  ci.yml       analyze + test on every push and pull request
  release.yml  signed APK on every v* tag
```

## Releases

Every tag that starts with `v` (for example `v0.0.1`) builds a signed APK
and attaches it to a GitHub Release. The version name comes from the tag and
the build number from the workflow run number.

Signing needs four repository secrets (Settings → Secrets and variables →
Actions):

| Secret | What it is |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | The upload keystore (`.jks`), base64-encoded |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Key alias (`upload`) |
| `ANDROID_KEY_PASSWORD` | Key password |

The release job stops with a clear error if any are missing, and checks the
APK isn't debug-signed. Keep a copy of the keystore in a password manager:
losing it means installed copies can't be updated.

To install: open the release on your phone, download the `.apk` and allow
installs from your browser when Android asks.

# LiftLog

A personal, offline-first strength-training tracker for Android: logging,
routines, an exercise library, stats, records, measurements and guided
progression. No accounts, no social feed, no paywall.

Built with Flutter, Riverpod, go_router and Drift. The full plan and
milestones are in [docs/PLAN.md](docs/PLAN.md).

## Status

- **M0** skeleton and CI: done (v0.0.1).
- **M1** database and exercise library: 876 seeded exercises with photos,
  search and filters, custom exercises, settings (kg/lb, theme, rest timer,
  bar and plates).
- **M2** live workout logging: sets by exercise type, previous column,
  supersets, rest timer with lock-screen alerts, plate and warm-up
  calculators, finish flow; every change is saved instantly.

## Project layout

```
lib/
  core/        theme, router
  data/        Drift database, DAOs, repositories, seed import
  domain/      pure Dart business logic, unit-tested
  features/    one folder per screen area
assets/exercises/   seed JSON + WebP photos (Free Exercise DB, public domain)
drift_schemas/      exported schema per version, for migration tests
tool/               build_exercise_seed.py (regenerates the seed assets)
test/          unit, database, migration and widget tests
.github/workflows/
  ci.yml       analyze + test on every push and pull request
  release.yml  signed APK on every v* tag
```

## Exercise data

The library comes from the public-domain
[Free Exercise DB](https://github.com/yuhonas/free-exercise-db).
`tool/build_exercise_seed.py` converts it: it maps muscles and equipment
onto the app's groups, picks an exercise type, gives each exercise a stable
UUID, and saves one 400 px WebP photo per exercise. The output is committed,
so the script only runs when the seed is refreshed.

## Database changes

Generated Drift code is committed; CI fails if it is stale. For any schema
change: bump `schemaVersion`, add the migration step, run
`dart run drift_dev make-migrations`, and fill in the generated migration
test.

## Releases

Every tag that starts with `v` (for example `v0.0.1`) builds a signed arm64 APK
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

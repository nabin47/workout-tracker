# Project: personal workout tracker (full-featured gym logger, no social)
- Flutter + Dart 3, Riverpod, go_router, Drift (SQLite), fl_chart.
- Offline-first. No accounts, no network calls except optional
  integrations the user switches on.
- No local machine: everything is built and released by GitHub Actions.
  Never ask me to run commands locally. Test on my Android phone via
  the APK from GitHub Releases.
- Follow docs/PLAN.md. Work on ONE milestone at a time. Tick its tasks
  in the plan as you finish them.
- Business logic goes in lib/domain/ as pure Dart with unit tests.
  UI never computes 1RM, PRs, volume or progression itself.
- Store weights in kg, timestamps in UTC, IDs as UUID strings.
  Soft-delete workouts and routines.
- Every schema change: bump schemaVersion, write the migration,
  add a migration test.
- Before each commit: flutter analyze (zero warnings) and flutter test.
- Keep the active workout saved on every change; losing a workout
  is the worst possible bug.
- End each milestone with: what changed, how to test it on the phone,
  and the tag to push.

# Workout Tracker: Market Analysis & Claude Code Build Plan

Dec 3, 2026 · @Nabin

## Summary

We're building a personal, offline-first strength-training tracker with the full feature set of a modern gym logger, minus the social layer: logging, routines, exercise library, stats, records, body measurements and guided progression. Everything popular trackers keep behind a paid tier (unlimited routines and custom exercises, full history, warm-up calculator, all measurements, progression suggestions) is simply included.

**Decisions this plan makes (change any of them before starting):**

- **Platform:** Flutter, Android first. The same codebase can ship to iOS and web later.
- **Data:** stored on the phone in SQLite (Drift). No account and no server in v1. Backups are a JSON/CSV export, with optional Google Drive backup later.
- **Build:** GitHub Actions only. Every tagged version produces an installable APK on GitHub Releases, so nothing needs installing on a computer.
- **Exercise data:** seeded from the public-domain Free Exercise DB (about 870 exercises), plus unlimited custom exercises.
- **Units:** kg by default with an lb toggle. Weights are always stored in kg internally.
- **Left out on purpose:** feed, followers, likes and comments, leaderboards, public profiles and sign-in.

**How to use this plan with Claude Code:** create an empty GitHub repo, save this doc as `docs/PLAN.md` (export it as Markdown), then paste the starter prompt from the last section into Claude Code. Work one milestone per session. Each milestone ends with a tagged APK that you install on your phone and test before moving on.

## Market analysis

The market splits into six kinds of tracker, and each has one idea worth copying. Products are deliberately described by type, not by name. The leading general-purpose logger is the model for our core: fast set entry and a generous free tier, but it caps free users at a few routines, a few custom exercises and a few months of stats. Prices are approximate US figures from late 2026.

| Kind of app | Best at | Typical pricing | Main weakness | What we borrow |
| --- | --- | --- | --- | --- |
| Market-leading social logger | Fast logging, polished stats, cross-device | Capped free tier; about $3/mo, $24/yr or $75 lifetime | Free history capped; social feed is noise for solo users | The whole core: set types, RPE, previous-set column, rest timer, plate calculator, PR alerts, muscle distribution, guided progression |
| Minimal logger | Fewest taps per set | Free with 3 routines; about $5/mo or $100 lifetime | Charts paid, small library, no programming help | The simplicity of the live workout screen |
| AI session generator | Builds each session from muscle recovery and equipment | Subscription only, about $16/mo | No free tier, no multi-week plan | Muscle recovery heatmap; equipment-aware suggestions |
| Plan-heavy tracker | Periodized plans and per-muscle analysis | Free logging; plans about $13/mo | Best features behind the paid tier | Per-muscle volume analysis; periodized plan structure |
| Program library app | Running well-known strength programs with automatic progression | Free library; paid personalised plans | No smartwatch app | Built-in program templates |
| Open-source trackers | Scriptable progression rules, self-hosting, data ownership | Free | Steep learning curve, dated UI | Rule-based progression engine; open data model |

**Gaps our app fills:**

- Everything the market leader charges for is free, with no history cap.
- Works fully offline with no account; your data never leaves the phone unless you export it.
- Rule-based progression without a scripting language: pick a rule per exercise.
- Import your history from other trackers' CSV exports, so switching costs nothing.
- A muscle recovery view built from your own logged sets.

## Feature specification

The MVP is a complete gym logger you can use from day one; v1 adds premium-level stats and a guided progression trainer; Later covers platform extras. Items marked *(extra)* are less common in mainstream trackers.

### MVP (milestones M0 to M4)

- **Live workout:** start an empty workout or start from a routine. The screen shows elapsed time, total volume and sets done, and keeps the screen on.
- **Set entry:** weight, reps and optional RPE (6 to 10 in half steps). Set types: normal, warm-up, drop set, failure. Tick a set to complete it.
- **Previous column:** each set shows what you did last time for that exercise and set number; tap it to copy the values.
- **Exercise types:** weight × reps, bodyweight reps, weighted bodyweight, assisted bodyweight, duration, distance + duration, weight + distance, reps only.
- **Supersets and circuits:** link two or more exercises; the rest timer starts after the last one in the group.
- **Rest timer:** auto-starts on set completion, default per exercise, ±15 s buttons, sound and vibration, and a persistent notification so it works with the phone locked.
- **Editing mid-workout:** add, remove, reorder and replace exercises; notes per exercise and per workout.
- **Plate calculator** (bar weight and your available plates) and **warm-up calculator** (usually a paid feature).
- **Live PR alerts:** heaviest weight, best estimated 1RM, best set volume and most reps at a weight, shown as a toast the moment a set beats them.
- **Crash safety:** the active workout is saved on every change, so it survives the app being killed. Finishing shows a summary; you can rename, adjust times, or discard.
- **History:** a list of past workouts, full edit of any past workout, and logging a past workout manually.
- **Routines:** unlimited routines in folders with target sets, rep ranges, weight and rest per exercise. Duplicate, reorder, and "save workout as routine". On finish, offer to update the routine with what you actually did.
- **Exercise library:** about 870 seeded exercises with primary and secondary muscles, equipment, instructions and an image. Search, filter by muscle and equipment, recently used first.
- **Custom exercises:** unlimited, with name, type, equipment, muscles and notes.
- **Exercise page:** history, records and a chart for each exercise.
- **Settings:** kg/lb, light/dark theme, default rest, bar and plate inventory, first day of week, RPE on/off, timer sound.
- **Backup:** full JSON export and restore.

### v1 (milestones M5 to M7)

- **Charts per exercise:** estimated 1RM, heaviest weight, best set volume, session volume and total reps, over 1 month, 3 months, 1 year or all time.
- **Records page:** rep-max table from 1RM to 12RM for each exercise.
- **Dashboard:** workouts per week, duration, weekly volume and streak.
- **Muscle distribution:** sets per muscle group per week (primary muscle counts 1, secondary 0.5), with a front/back body heatmap.
- **Recovery view** *(extra)*: muscles shaded by days since last trained.
- **Calendar** of workout days and a **monthly report**.
- **Measurements:** body weight, body fat %, and waist, chest, arms, forearms, thighs, calves, neck, hips and shoulders; charts for each; progress photos kept on the phone.
- **Progression engine (Trainer):** pick a rule per routine exercise: double progression, linear increase, or RPE-based. The live workout shows the suggested weight and reps. Automatic deload after a set number of failed sessions *(extra)*.
- **Program generator:** a short questionnaire (goal, days per week, equipment, experience) builds a routine set from rules, with a weekly progress report. No AI service needed.
- **Program templates** *(extra)*: Push/Pull/Legs, Upper/Lower, 3-day full body, 5×5, a beginner plan and a dumbbell-only home plan.
- **Import and export:** CSV export in a widely used tracker column layout; CSV import from other trackers' exports with exercise-name matching and a review screen for unmatched names.
- **Health Connect:** write finished workouts; read body weight.
- **Share card:** a workout summary saved as an image to share anywhere you like. This is the only sharing; there is no feed.

### Later

- Home screen widget (this week's stats, quick start of the next routine).
- Automatic Google Drive backup.
- Wear OS companion app for logging from the wrist.
- iOS build and an installable web version from the same code.
- Sync to a third-party fitness service (needs a registered API app with that service).

## Tech stack and architecture

Flutter with a local SQLite database fits the way you work: one codebase for Android now and iOS or web later, and APKs built entirely in GitHub Actions. The calculation logic lives in plain Dart with no UI, so it can be tested thoroughly.

| Layer | Choice | Why |
| --- | --- | --- |
| Framework | Flutter (stable), Dart 3 | One codebase for Android, iOS and web; builds in CI with no local setup |
| State | Riverpod | Testable, no global singletons |
| Navigation | go\_router | Deep links for widgets and notifications later |
| Database | Drift (SQLite) | Typed queries, reactive streams, versioned migrations |
| Charts | fl\_chart | Line and bar charts for stats |
| Rest timer | flutter\_local\_notifications + foreground service | Timer keeps running with the screen off |
| Health | health package | Health Connect read and write |
| Files | file\_picker, share\_plus, csv | Import, export and the share card |
| CI/CD | GitHub Actions | Analyze and test on every push; signed APK on every tag |

**Data model (core tables):**

| Table | Key fields |
| --- | --- |
| exercises | id, name, type, equipment, primary\_muscle, secondary\_muscles, instructions, image, is\_custom, archived |
| routine\_folders | id, name, sort\_order |
| routines | id, folder\_id, name, notes, sort\_order |
| routine\_exercises | id, routine\_id, exercise\_id, sort\_order, superset\_group, rest\_seconds, notes, progression\_rule (JSON) |
| routine\_sets | id, routine\_exercise\_id, sort\_order, set\_type, reps\_min, reps\_max, weight\_kg, rpe, duration\_s, distance\_m |
| workouts | id, name, routine\_id, started\_at, ended\_at, notes, is\_active |
| workout\_exercises | id, workout\_id, exercise\_id, sort\_order, superset\_group, notes |
| workout\_sets | id, workout\_exercise\_id, sort\_order, set\_type, weight\_kg, reps, rpe, duration\_s, distance\_m, completed\_at |
| personal\_records | exercise\_id, kind, value, workout\_set\_id, achieved\_at (rebuildable cache) |
| measurements | id, kind, value, unit, taken\_at |
| progress\_photos | id, file\_path, taken\_at, note |
| settings | key, value |

**Data rules Claude Code must follow:** IDs are UUID strings so sync can be added later; timestamps are UTC; weights are stored in kg and converted only for display; deletes are soft (a `deleted_at` column) for workouts and routines; every schema change ships with a Drift migration and a migration test.

**Folder layout:**

```
lib/
  core/        theme, router, units, formatting
  data/        drift database, tables, DAOs, repositories, seed
  domain/      pure Dart: one_rm.dart, plates.dart, warmup.dart,
               pr_detector.dart, progression/, muscle_volume.dart,
               csv_import/, csv_export/
  features/    workout/, routines/, exercises/, history/,
               stats/, measurements/, settings/
assets/exercises/   seed JSON + images (Free Exercise DB, public domain)
test/  integration_test/
.github/workflows/  ci.yml, release.yml
```

Estimated 1RM uses the Epley formula, shown as a display formula below; a setting can switch to Brzycki.

```latex
\text{1RM} = w \left(1 + \frac{r}{30}\right)
```

## Work plan for Claude Code

Ten milestones, each small enough for one or two Claude Code sessions and each ending in a tagged APK you test on your phone. M0 to M4 make the MVP (tag v0.5); M5 to M7 make v1 (tag v1.0). Don't start a milestone until the previous one's "Done when" checks pass on a real phone.

&#91;embedded content: roadmap · 3 phases, 2 release gates\]

Each gate is a tagged release you install and use before the next phase starts.

### M0: Repo, skeleton and CI

- [x] Create the Flutter app (package `com.nabin.liftlog`; rename freely) with Riverpod, go\_router, Drift and the lint set `flutter_lints`.
- [x] Bottom navigation with empty screens: Workout, Routines, Exercises, History, Profile/Stats.
- [x] `ci.yml`: `flutter analyze` and `flutter test` on every push and pull request.
- [x] `release.yml`: on a `v*` tag, build a signed release APK and attach it to a GitHub Release. Keystore, alias and passwords come from repository secrets.
- [x] Write `CLAUDE.md` (starter text in the last section) and a short README.

Done when: pushing tag `v0.0.1` produces an APK that installs on your phone and shows the five tabs.

### M1: Database and exercise library

- [x] All Drift tables from the data model, schema version 1, with DAOs and repositories. *(Done for exercises and settings; workout and routine DAOs are added in M2/M3 next to the screens that use them. Schema v1 is exported in `drift_schemas/` with a schema test.)*
- [x] Seed script that converts Free Exercise DB JSON into `assets/exercises/` and maps its muscles onto our muscle groups; images compressed to WebP. *(One start-position photo per exercise at 400 px: 873 images, about 9 MB.)*
- [x] Exercises tab: search, muscle and equipment filters, recently used *(appears once workouts are logged in M2)*, detail page with instructions and image.
- [x] Create, edit and archive custom exercises.
- [x] Settings screen with kg/lb, theme, default rest, bar and plate inventory.

Done when: the library opens offline in under a second and a custom exercise survives an app restart.

### M2: Live workout logging (the core)

- [x] Start empty workout; add exercises from the library picker; sets with weight, reps, RPE and set type. *(RPE column can be hidden in Settings. Set types: normal, warm-up, drop, failure.)*
- [x] Previous column from the last workout containing that exercise; tap to copy. *(Ticking an empty set also copies last time's values. New exercises start with last time's set count.)*
- [x] Inputs adapt to the exercise type (duration, distance, assisted weight and so on).
- [x] Supersets: select exercises and group them; shared colour band. *(The rest timer only starts after the last exercise of the superset.)*
- [x] Rest timer with persistent notification, sound and vibration, ±15 s, per-exercise default. *(A countdown notification plus an exact alarm for the end, rather than a foreground service; the timer survives an app kill.)*
- [x] Reorder, replace and remove exercises; notes; plate calculator and warm-up calculator sheets.
- [x] Save the active workout on every change; resume banner after an app kill. *(Every edit is written to SQLite immediately; covered by a kill-and-reopen test on an on-disk database.)*
- [x] Finish flow: summary, rename, adjust start and end time, discard with confirmation. *(Unticked sets are removed on finish, with a warning first. PR celebrations come with records in M4.)*
- [x] Domain unit tests: 1RM, plate maths (including impossible loads), warm-up sets, unit conversion.

Done when: you log a real gym session end to end, kill the app mid-workout, reopen it, and nothing is lost.

### M3: Routines

- [ ] Routine editor with target sets, rep range, weight and rest; folders; reorder; duplicate; delete.
- [ ] Start a workout from a routine, prefilled with targets and previous values.
- [ ] "Save as routine" from any finished workout; on finish, offer to update the routine with the values you used.

Done when: your current home split runs as a routine for a full week.

### M4: History, records and exercise stats (MVP release)

- [ ] History list grouped by month with volume and duration; open, edit or delete a past workout; add a past workout manually.
- [ ] PR detector (pure Dart, unit-tested) and live PR toasts; records cache rebuilt after edits or deletes.
- [ ] Exercise page: history list, records, and one chart (estimated 1RM over time).
- [ ] JSON backup export and restore through the share sheet.

Done when: editing an old workout correctly updates PRs, and a backup restored on a fresh install matches the original. Tag `v0.5.0`.

### M5: Stats dashboard and measurements

- [ ] All per-exercise charts with 1M / 3M / 1Y / All ranges; rep-max table.
- [ ] Dashboard: workouts per week, duration, weekly volume, streak.
- [ ] Muscle distribution (sets per muscle per week) and a front/back body heatmap drawn as SVG.
- [ ] Recovery view: muscles shaded by days since last trained.
- [ ] Calendar of workout days and a monthly report screen.
- [ ] Measurements: all body parts, charts, and progress photos stored in the app folder.

Done when: dashboard numbers match a hand calculation from three seeded test workouts.

### M6: Progression engine and programs (Trainer)

- [ ] Rule types: double progression (hit the top of the rep range on all sets, then add weight), linear (add a fixed increment after a successful session), RPE target (adjust weight to land on the target RPE).
- [ ] Deload rule: after N failed sessions, drop the weight by a set percentage.
- [ ] Suggested weight and reps shown in the live workout and prefilled when starting a routine.
- [ ] Program generator questionnaire and the six built-in templates.
- [ ] Weekly progress report: lifts that progressed, stalled or deloaded.
- [ ] Exhaustive unit tests for every rule, including unit rounding to your plate inventory.

Done when: a simulated 8-week log produces the expected weight for each rule.

### M7: Import, export and Health Connect

- [ ] CSV export in a widely used tracker column layout; measurements export.
- [ ] CSV import from other trackers' exports: parse, match exercise names (exact, then alias table, then fuzzy), and a review screen to map or create the unmatched ones; supersets kept where the file has them.
- [ ] Health Connect: write finished workouts with duration; read body weight into measurements.
- [ ] Workout share card rendered as a PNG.

Done when: a real export from your current tracker (if you have one) imports with every exercise mapped. Tag `v1.0.0`.

### M8: Polish

- [ ] Home screen widget, accessibility pass (font scaling, TalkBack labels, contrast), empty states and onboarding.
- [ ] Performance check: history with 1,000 workouts scrolls smoothly; app cold start under 2 seconds.

### M9: Later

- [ ] Google Drive auto-backup, Wear OS companion, iOS and web builds, sync to a third-party fitness service.

## Testing, release and risks

The numbers are what matter in a tracker, so every calculation gets unit tests and every schema change gets a migration test before UI polish.

**Testing**

- Unit tests for everything in `lib/domain/`: 1RM, plates, warm-ups, PR detection, progression rules, muscle volume, CSV parsing. Aim for over 90% coverage there.
- Drift tests against an in-memory database, plus a test per migration that upgrades from every earlier schema.
- Widget tests for the live workout screen: add set, complete set, superset rest, PR toast.
- One `integration_test` that logs a full workout from a routine and checks history and records.
- Manual check on your phone for each tagged APK using the milestone's "Done when" line.

**Release**

- Version follows `MAJOR.MINOR.PATCH+build`; the build number comes from the GitHub run number.
- Create the upload keystore once (Claude Code can generate it in a CI job and print it as base64 for you to store as a secret, then delete the job). Losing it means you can't update the installed app, so keep a copy in a password manager.
- Install from GitHub Releases on your phone. A Play Store release later needs an AAB build target, a privacy policy page and the Health Connect permissions declaration.

| Risk | Mitigation |
| --- | --- |
| Rest timer stops when Android kills the app | Foreground service with a notification; test on your own phone with battery saver on |
| Data loss from a bad migration | Migration tests in CI; automatic JSON backup before each migration runs |
| Exercise images bloat the APK | WebP at about 400 px; lazy loading; keep the APK under 40 MB |
| CSV import mismatches exercise names | Alias table plus a manual review screen; never drop unmatched rows silently |
| Scope creep (it's a big feature list) | Use the MVP for two weeks at the gym before starting v1 |
| Health Connect permissions rejected on Play Store | Keep it optional and behind a setting; only request when switched on |

## Starter prompt and CLAUDE.md

Paste this into Claude Code for the first session, after saving this doc as `docs/PLAN.md` in the repo. Claude Code will save the second half as `CLAUDE.md`, which it rereads every session.

```markdown
Read docs/PLAN.md fully. We are building it milestone by milestone.
Start with M0 only. Before writing code, list the M0 tasks back to me
and any questions. Then implement, run analyze and tests, commit,
and tell me the exact tag to push to get the APK.

Save the following as CLAUDE.md:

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
```

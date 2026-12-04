import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/app.dart';
import 'package:liftlog/data/database/app_database.dart';
import 'package:liftlog/core/services/rest_alerts.dart';
import 'package:liftlog/data/providers.dart';

import 'test_database.dart';

/// Real seed JSON, read once per test file (file IO can't run inside
/// testWidgets' fake async zone).
late String seedJson;

Future<void> loadSeedOnce() async => seedJson = await loadSeedFromDisk();

/// Pumps the whole app on a fresh in-memory database with the real library.
Future<AppDatabase> pumpApp(
  WidgetTester tester, {
  FakeRestAlerts? alerts,
}) async {
  // A typical phone screen (about 411 × 914 logical pixels).
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);

  final db = newTestDatabase();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    // Unmounting cancels the app's database streams; drift finishes those
    // cancellations and its close on timers, and widget tests run on a fake
    // clock. So: let cancellations settle, start the close, advance the
    // clock, then wait for it.
    await tester.pump(const Duration(seconds: 1));
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        exerciseSeedLoaderProvider.overrideWithValue(() async => seedJson),
        restAlertsProvider.overrideWithValue(alerts ?? FakeRestAlerts()),
      ],
      child: const LiftLogApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

/// Scrolls the first scrollable until [finder] is visible, then taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

/// Records rest alerts instead of posting notifications.
class FakeRestAlerts implements RestAlerts {
  final scheduled = <({DateTime endsAt, String next})>[];
  var cancels = 0;
  var prepared = 0;

  @override
  Future<void> prepare() async => prepared++;

  @override
  Future<void> schedule({
    required DateTime endsAt,
    required String nextExercise,
  }) async => scheduled.add((endsAt: endsAt, next: nextExercise));

  @override
  Future<void> cancel() async => cancels++;
}

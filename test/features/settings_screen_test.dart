import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/data/repositories/settings_repository.dart';
import 'package:liftlog/domain/units.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

void main() {
  setUpAll(loadSeedOnce);

  Future<void> openSettings(WidgetTester tester) async {
    await tapTab(tester, 'Stats');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('switching to lb converts the default bar and plates', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await openSettings(tester);
    expect(find.text('20 kg'), findsOneWidget);

    await tester.tap(find.text('lb'));
    await tester.pumpAndSettle();
    expect(find.text('45 lb'), findsOneWidget);
    expect((await SettingsRepository(db).get()).unit, WeightUnit.lb);

    await scrollAndTap(tester, find.text('Plates'));
    expect(find.text('45 lb'), findsOneWidget);
    expect(find.text('2.5 lb'), findsOneWidget);
  });

  testWidgets('bar weight and rest timer are saved', (tester) async {
    final db = await pumpApp(tester);
    await openSettings(tester);

    await tester.tap(find.text('Bar weight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '15');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('15 kg'), findsOneWidget);

    await tester.tap(find.text('Default rest timer'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('1:30'));

    final saved = await SettingsRepository(db).get();
    expect(saved.barWeightKg, 15);
    expect(saved.defaultRestSeconds, 90);
  });

  testWidgets('plates: add, change pairs, remove', (tester) async {
    final db = await pumpApp(tester);
    await openSettings(tester);
    await scrollAndTap(tester, find.text('Plates'));

    await tester.tap(find.text('Add plate'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0,5');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('0.5 kg'), findsOneWidget);

    await tester.tap(find.byTooltip('One pair more').last);
    await tester.pumpAndSettle();
    expect(find.text('3 pairs'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove plate').first); // 25 kg
    await tester.pumpAndSettle();
    expect(find.text('25 kg'), findsNothing);

    final plates = (await SettingsRepository(db).get()).plates;
    expect(plates.map((p) => p.weightKg), [20, 15, 10, 5, 2.5, 1.25, 0.5]);
    expect(plates.last.pairs, 3);
  });
}

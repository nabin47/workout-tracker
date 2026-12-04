import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';

void main() {
  setUpAll(loadSeedOnce);

  testWidgets('shows the five tabs and opens on Workout', (tester) async {
    await pumpApp(tester);

    final bar = find.byType(NavigationBar);
    expect(bar, findsOneWidget);
    for (final label in [
      'Workout',
      'Routines',
      'Exercises',
      'History',
      'Stats',
    ]) {
      expect(
        find.descendant(of: bar, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.textContaining('Live logging arrives in M2'), findsOneWidget);
  });

  testWidgets('tapping a tab switches the page', (tester) async {
    await pumpApp(tester);

    const tabOrder = ['Workout', 'Routines', 'Exercises', 'History', 'Stats'];
    final cases = {
      'Routines': 'Coming in M3',
      'Exercises': 'Search exercises',
      'History': 'Coming in M4',
      'Stats': 'arrive in M4 and M5',
      'Workout': 'Live logging arrives in M2',
    };
    for (final entry in cases.entries) {
      await tapTab(tester, entry.key);
      expect(find.textContaining(entry.value), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        tabOrder.indexOf(entry.key),
      );
    }
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

void main() {
  setUpAll(loadSeedOnce);

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField).first, text);
    await tester.pumpAndSettle();
  }

  testWidgets('library is seeded and searchable', (tester) async {
    final db = await pumpApp(tester);
    expect(await db.exercisesDao.countAll(), 876);

    await tapTab(tester, 'Exercises');
    expect(find.byType(ListTile), findsWidgets);

    await search(tester, 'barbell bench medium');
    expect(find.text('Barbell Bench Press - Medium Grip'), findsOneWidget);

    await search(tester, 'zzzz no such lift');
    expect(find.textContaining('No exercises match'), findsOneWidget);
  });

  testWidgets('opens the detail page with instructions', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, 'Exercises');
    await search(tester, 'barbell bench medium');
    await tester.tap(find.text('Barbell Bench Press - Medium Grip'));
    await tester.pumpAndSettle();

    expect(find.text('Chest'), findsOneWidget);
    expect(find.text('Barbell'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('How to do it'), 120);
    expect(find.text('How to do it'), findsOneWidget);
    // Library exercises can't be edited.
    expect(find.byTooltip('Edit'), findsNothing);
  });

  testWidgets('create, edit and archive a custom exercise', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, 'Exercises');

    // Create.
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('New exercise'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Landmine Press');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('New exercise'), findsNothing);

    await search(tester, 'landmine press');
    expect(find.text('Landmine Press'), findsOneWidget);
    expect(find.textContaining('Custom'), findsWidgets);

    // Edit.
    await tester.tap(find.text('Landmine Press'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Landmine Press (one arm)',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Landmine Press (one arm)'), findsWidgets);

    // Archive from the detail page.
    await tester.tap(find.byType(PopupMenuButton<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Archived:'), findsOneWidget);

    // Back in the library it is hidden, and shows under "Show archived".
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Landmine Press (one arm)'), findsNothing);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show archived'));
    await tester.pumpAndSettle();
    expect(find.text('Landmine Press (one arm)'), findsOneWidget);
  });

  testWidgets('duplicate names are rejected', (tester) async {
    await pumpApp(tester);
    await tapTab(tester, 'Exercises');
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'barbell bench press - medium grip',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('An exercise with this name already exists'),
      findsOneWidget,
    );
    expect(find.text('New exercise'), findsOneWidget);
  });
}

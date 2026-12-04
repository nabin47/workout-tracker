import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/providers.dart';
import '../../domain/duration_format.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/workout/workout.dart';
import '../../domain/workout/workout_logic.dart';
import 'plate_calculator_sheet.dart';
import 'set_row.dart';
import 'warmup_sheet.dart';
import 'workout_actions.dart';

/// Colours for superset bands, picked by group order.
const supersetColors = [
  Color(0xFF1E88E5),
  Color(0xFFD81B60),
  Color(0xFF8E24AA),
  Color(0xFFF4511E),
  Color(0xFF00897B),
  Color(0xFF6D4C41),
];

enum _Action {
  notes,
  rest,
  superset,
  leaveSuperset,
  replace,
  plates,
  warmup,
  details,
  remove,
}

class ExerciseCard extends ConsumerWidget {
  const ExerciseCard({
    super.key,
    required this.session,
    required this.entry,
    required this.settings,
    this.supersetSlot,
  });

  final WorkoutSession session;
  final WorkoutExerciseEntry entry;
  final AppSettings settings;
  final int? supersetSlot;

  Future<void> _onAction(BuildContext context, WidgetRef ref, _Action a) async {
    switch (a) {
      case _Action.notes:
        await editEntryNotes(context, ref, entry);
      case _Action.rest:
        await editExerciseRest(context, ref, entry);
      case _Action.superset:
        await makeSuperset(context, ref, session, entry);
      case _Action.leaveSuperset:
        await ref.read(workoutRepositoryProvider).leaveSuperset(entry.id);
      case _Action.replace:
        await replaceExercise(context, ref, entry);
      case _Action.plates:
        await showPlateCalculator(context, initialKg: _heaviest());
      case _Action.warmup:
        await showWarmupSheet(context, entry: entry, workingKg: _heaviest());
      case _Action.details:
        context.go(AppRoutes.exercise(entry.exercise.id));
      case _Action.remove:
        await removeExercise(context, ref, entry);
    }
  }

  double? _heaviest() {
    double? best;
    for (final s in entry.sets) {
      final w = s.weightKg;
      if (w != null && (best == null || w > best)) best = w;
    }
    return best;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final type = entry.exercise.type;
    final previous =
        ref.watch(previousSetsProvider(entry.exercise.id)).value ?? const [];
    final matches = matchPrevious(entry.sets, previous);
    final labels = setLabels(entry.sets);
    final band = supersetSlot == null
        ? null
        : supersetColors[supersetSlot! % supersetColors.length];
    final rest =
        entry.exercise.defaultRestSeconds ?? settings.defaultRestSeconds;

    final headerStyle = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Card(
      margin: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: band == null
            ? null
            : BoxDecoration(
                border: Border(left: BorderSide(color: band, width: 5)),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 0, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.exercise.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          [
                            if (band != null) 'Superset',
                            'Rest ${formatMinSec(rest)}',
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: band ?? scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<_Action>(
                    tooltip: 'Exercise options',
                    onSelected: (a) => _onAction(context, ref, a),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: _Action.notes,
                        child: Text('Notes'),
                      ),
                      PopupMenuItem(
                        value: _Action.rest,
                        child: Text('Rest timer (${formatMinSec(rest)})'),
                      ),
                      if (entry.supersetGroup == null)
                        const PopupMenuItem(
                          value: _Action.superset,
                          child: Text('Superset with…'),
                        )
                      else
                        const PopupMenuItem(
                          value: _Action.leaveSuperset,
                          child: Text('Remove from superset'),
                        ),
                      const PopupMenuItem(
                        value: _Action.plates,
                        child: Text('Plate calculator'),
                      ),
                      if (type.hasWeight)
                        const PopupMenuItem(
                          value: _Action.warmup,
                          child: Text('Warm-up sets'),
                        ),
                      const PopupMenuItem(
                        value: _Action.details,
                        child: Text('How to do it'),
                      ),
                      const PopupMenuItem(
                        value: _Action.replace,
                        child: Text('Replace'),
                      ),
                      PopupMenuItem(
                        value: _Action.remove,
                        child: Text(
                          'Remove',
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (entry.notes != null)
              InkWell(
                onTap: () => editEntryNotes(context, ref, entry),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                  child: Text(
                    entry.notes!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: kSetColumnWidth,
                    child: Text(
                      'SET',
                      textAlign: TextAlign.center,
                      style: headerStyle,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'PREVIOUS',
                      textAlign: TextAlign.center,
                      style: headerStyle,
                    ),
                  ),
                  for (final f in fieldsFor(type))
                    Expanded(
                      flex: 2,
                      child: Text(
                        fieldTitle(f, type, settings.unit).toUpperCase(),
                        textAlign: TextAlign.center,
                        style: headerStyle,
                      ),
                    ),
                  if (showsRpe(type, settings))
                    SizedBox(
                      width: kRpeColumnWidth,
                      child: Text(
                        'RPE',
                        textAlign: TextAlign.center,
                        style: headerStyle,
                      ),
                    ),
                  const SizedBox(width: kCheckColumnWidth),
                ],
              ),
            ),
            for (var i = 0; i < entry.sets.length; i++)
              SetRow(
                key: ValueKey(entry.sets[i].id),
                session: session,
                entry: entry,
                set: entry.sets[i],
                label: labels[i],
                previous: matches[entry.sets[i].id],
                settings: settings,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: TextButton.icon(
                onPressed: () =>
                    ref.read(workoutRepositoryProvider).addSet(entry.id),
                icon: const Icon(Icons.add),
                label: const Text('Add set'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

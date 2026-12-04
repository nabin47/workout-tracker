import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../core/widgets/text_input_dialog.dart';
import '../../data/providers.dart';
import '../../domain/duration_format.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/workout/workout.dart';
import '../../domain/workout/workout_logic.dart';
import 'rest_timer_controller.dart';

// The live workout's actions. Each one writes to the database right away;
// the screen redraws from the database stream.

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Ticks or unticks a set. Ticking an empty set fills it from last time;
/// ticking starts the rest timer (after the last exercise of a superset).
Future<void> toggleSet(
  BuildContext context,
  WidgetRef ref, {
  required WorkoutSession session,
  required WorkoutExerciseEntry entry,
  required WorkoutSetEntry set,
  required PreviousSet? previous,
}) async {
  final repo = ref.read(workoutRepositoryProvider);
  if (set.isCompleted) {
    await repo.setCompleted(set.id, false);
    return;
  }
  var effective = set;
  final copy = valuesToCopy(set, previous);
  if (copy != null) effective = withValues(set, copy);
  final problem = completionProblem(entry.exercise.type, effective);
  if (problem != null) {
    if (context.mounted) _snack(context, problem);
    return;
  }
  // A stale warning would cover the rest timer bar.
  if (context.mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
  if (copy != null) await repo.fillSet(set.id, copy);
  await repo.setCompleted(set.id, true);
  // Never wait on the vibration: it must not delay the rest timer.
  unawaited(HapticFeedback.lightImpact());
  if (restsAfter(session, entry.id)) {
    final settings = ref.read(settingsProvider).value ?? const AppSettings();
    final seconds =
        entry.exercise.defaultRestSeconds ?? settings.defaultRestSeconds;
    await ref
        .read(restTimerProvider.notifier)
        .start(seconds, nextUpName(session, entry.id, set.id));
  }
}

Future<void> addExercises(
  BuildContext context,
  WidgetRef ref,
  String workoutId,
) async {
  final ids = await context.push<List<String>>(AppRoutes.addExercises);
  if (ids == null || ids.isEmpty) return;
  await ref.read(workoutRepositoryProvider).addExercises(workoutId, ids);
}

Future<void> replaceExercise(
  BuildContext context,
  WidgetRef ref,
  WorkoutExerciseEntry entry,
) async {
  final hasDone = entry.sets.any((s) => s.isCompleted);
  if (hasDone &&
      !await confirm(
        context: context,
        title: 'Replace ${entry.exercise.name}?',
        message: 'Its sets stay, but the values you entered are cleared.',
        confirmLabel: 'Choose exercise',
      )) {
    return;
  }
  if (!context.mounted) return;
  final ids = await context.push<List<String>>(AppRoutes.replaceExercise);
  if (ids == null || ids.isEmpty) return;
  await ref
      .read(workoutRepositoryProvider)
      .replaceExercise(entry.id, ids.first);
}

Future<void> removeExercise(
  BuildContext context,
  WidgetRef ref,
  WorkoutExerciseEntry entry,
) async {
  final done = entry.sets.where((s) => s.isCompleted).length;
  if (done > 0 &&
      !await confirm(
        context: context,
        title: 'Remove ${entry.exercise.name}?',
        message:
            '$done completed ${done == 1 ? 'set' : 'sets'} will be deleted.',
        confirmLabel: 'Remove',
        destructive: true,
      )) {
    return;
  }
  await ref.read(workoutRepositoryProvider).removeExercise(entry.id);
}

Future<void> editEntryNotes(
  BuildContext context,
  WidgetRef ref,
  WorkoutExerciseEntry entry,
) async {
  final text = await showTextInputDialog(
    context: context,
    title: 'Notes: ${entry.exercise.name}',
    initial: entry.notes ?? '',
    hint: 'Seat height, grip, how it felt…',
    maxLines: 5,
  );
  if (text != null) {
    await ref.read(workoutRepositoryProvider).setEntryNotes(entry.id, text);
  }
}

Future<void> editWorkoutNotes(
  BuildContext context,
  WidgetRef ref,
  WorkoutSession session,
) async {
  final text = await showTextInputDialog(
    context: context,
    title: 'Workout notes',
    initial: session.notes ?? '',
    maxLines: 6,
  );
  if (text != null) {
    await ref.read(workoutRepositoryProvider).setWorkoutNotes(session.id, text);
  }
}

Future<void> renameWorkout(
  BuildContext context,
  WidgetRef ref,
  WorkoutSession session,
) async {
  final text = await showTextInputDialog(
    context: context,
    title: 'Workout name',
    initial: session.name,
  );
  if (text != null && text.trim().isNotEmpty) {
    await ref.read(workoutRepositoryProvider).rename(session.id, text);
  }
}

const restChoices = [30, 45, 60, 75, 90, 105, 120, 150, 180, 210, 240, 300];

/// Per-exercise rest time (stored on the exercise, used in every workout).
Future<void> editExerciseRest(
  BuildContext context,
  WidgetRef ref,
  WorkoutExerciseEntry entry,
) async {
  final settings = ref.read(settingsProvider).value ?? const AppSettings();
  final current = entry.exercise.defaultRestSeconds;
  // -1 means "use the default".
  final picked = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Rest after ${entry.exercise.name}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              title: Text(
                'Default (${formatMinSec(settings.defaultRestSeconds)})',
              ),
              trailing: current == null ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, -1),
            ),
            for (final s in restChoices)
              ListTile(
                title: Text(formatMinSec(s)),
                trailing: current == s ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, s),
              ),
          ],
        ),
      ),
    ),
  );
  if (picked == null) return;
  await ref
      .read(exerciseRepositoryProvider)
      .setDefaultRest(entry.exercise.id, picked == -1 ? null : picked);
}

Future<void> makeSuperset(
  BuildContext context,
  WidgetRef ref,
  WorkoutSession session,
  WorkoutExerciseEntry entry,
) async {
  final others = session.exercises.where((e) => e.id != entry.id).toList();
  if (others.isEmpty) {
    _snack(context, 'Add another exercise first');
    return;
  }
  final picked = await showDialog<Set<String>>(
    context: context,
    builder: (context) => _SupersetDialog(entry: entry, others: others),
  );
  if (picked == null || picked.isEmpty) return;
  await ref.read(workoutRepositoryProvider).makeSuperset(session.id, {
    entry.id,
    ...picked,
  });
}

class _SupersetDialog extends StatefulWidget {
  const _SupersetDialog({required this.entry, required this.others});

  final WorkoutExerciseEntry entry;
  final List<WorkoutExerciseEntry> others;

  @override
  State<_SupersetDialog> createState() => _SupersetDialogState();
}

class _SupersetDialogState extends State<_SupersetDialog> {
  final _picked = <String>{};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Superset ${widget.entry.exercise.name} with'),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in widget.others)
              CheckboxListTile(
                value: _picked.contains(e.id),
                title: Text(e.exercise.name),
                onChanged: (on) => setState(
                  () => on! ? _picked.add(e.id) : _picked.remove(e.id),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _picked.isEmpty
              ? null
              : () => Navigator.pop(context, _picked),
          child: const Text('Group'),
        ),
      ],
    );
  }
}

/// Drag to reorder exercises; saved when you tap Done.
Future<void> reorderExercises(
  BuildContext context,
  WidgetRef ref,
  WorkoutSession session,
) async {
  final order = await showModalBottomSheet<List<String>>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _ReorderSheet(session: session),
  );
  if (order != null) {
    await ref.read(workoutRepositoryProvider).reorder(session.id, order);
  }
}

class _ReorderSheet extends StatefulWidget {
  const _ReorderSheet({required this.session});

  final WorkoutSession session;

  @override
  State<_ReorderSheet> createState() => _ReorderSheetState();
}

class _ReorderSheetState extends State<_ReorderSheet> {
  late final _entries = [...widget.session.exercises];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Text(
                    'Reorder exercises',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, [
                      for (final e in _entries) e.id,
                    ]),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ReorderableListView(
                shrinkWrap: true,
                // onReorderItem already adjusts the target index for the
                // removed item.
                onReorderItem: (from, to) => setState(
                  () => _entries.insert(to, _entries.removeAt(from)),
                ),
                children: [
                  for (final e in _entries)
                    ListTile(
                      key: ValueKey(e.id),
                      leading: const Icon(Icons.drag_handle),
                      title: Text(e.exercise.name),
                      subtitle: Text(
                        '${e.sets.length} ${e.sets.length == 1 ? 'set' : 'sets'}'
                        '${e.supersetGroup != null ? ' · superset' : ''}',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> discardWorkout(
  BuildContext context,
  WidgetRef ref,
  String workoutId,
) async {
  if (!await confirm(
    context: context,
    title: 'Discard this workout?',
    message: 'Everything you logged in it will be thrown away.',
    confirmLabel: 'Discard',
    destructive: true,
  )) {
    return;
  }
  await ref.read(workoutRepositoryProvider).discard(workoutId);
  await ref.read(restTimerProvider.notifier).stop();
  if (context.mounted) {
    context.go(AppRoutes.workout);
    _snack(context, 'Workout discarded');
  }
}

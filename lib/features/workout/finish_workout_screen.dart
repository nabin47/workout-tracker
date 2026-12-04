import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/providers.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units.dart';
import '../../domain/workout/set_format.dart';
import '../../domain/workout/workout.dart';
import '../../domain/workout/workout_logic.dart';
import 'rest_timer_controller.dart';
import 'workout_actions.dart';

/// Summary, name, start/end time and notes; Save ends the workout.
class FinishWorkoutScreen extends ConsumerStatefulWidget {
  const FinishWorkoutScreen({super.key});

  @override
  ConsumerState<FinishWorkoutScreen> createState() =>
      _FinishWorkoutScreenState();
}

class _FinishWorkoutScreenState extends ConsumerState<FinishWorkoutScreen> {
  final _name = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _start; // local
  DateTime? _end; // local
  String? _loadedFor;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _load(WorkoutSession s) {
    if (_loadedFor == s.id) return;
    _loadedFor = s.id;
    _name.text = s.name;
    _notes.text = s.notes ?? '';
    _start = s.startedAt.toLocal();
    _end = ref.read(clockProvider)();
  }

  Future<DateTime?> _pick(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: initial.subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _save(WorkoutSession s) async {
    setState(() => _saving = true);
    await ref
        .read(workoutRepositoryProvider)
        .finish(
          s.id,
          name: _name.text,
          startedAt: _start!.toUtc(),
          endedAt: _end!.toUtc(),
          notes: _notes.text,
        );
    await ref.read(restTimerProvider.notifier).stop();
    if (!mounted) return;
    context.go(AppRoutes.workout);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Workout saved 💪')));
  }

  @override
  Widget build(BuildContext context) {
    final activeId = ref.watch(activeWorkoutIdProvider).value;
    final session = activeId == null
        ? null
        : ref.watch(workoutSessionProvider(activeId)).value;
    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Finish workout')),
        body: const Center(child: Text('No workout in progress.')),
      );
    }
    _load(session);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final summary = summarizeWorkout(session, _end!.toUtc());
    final timeError = validateWorkoutTimes(
      _start!.toUtc(),
      _end!.toUtc(),
      ref.read(clockProvider)().toUtc(),
    );
    final theme = Theme.of(context);
    final loc = MaterialLocalizations.of(context);
    String fmt(DateTime d) =>
        '${loc.formatMediumDate(d)}, ${loc.formatTimeOfDay(TimeOfDay.fromDateTime(d))}';

    return Scaffold(
      appBar: AppBar(title: const Text('Finish workout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              _Stat('Duration', formatDuration(summary.duration.inSeconds)),
              _Stat(
                'Volume',
                formatWeight(summary.volumeKg, settings.unit, withUnit: true),
              ),
              _Stat('Sets', '${summary.completedSets}'),
              _Stat('Exercises', '${summary.exerciseCount}'),
            ],
          ),
          if (summary.droppedSets > 0) ...[
            const SizedBox(height: 12),
            Card(
              color: theme.colorScheme.tertiaryContainer,
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(
                  '${summary.droppedSets} unticked '
                  '${summary.droppedSets == 1 ? 'set' : 'sets'} will be removed'
                  '${summary.droppedExercises > 0 ? ', and ${summary.droppedExercises} '
                            '${summary.droppedExercises == 1 ? 'exercise' : 'exercises'} with none done' : ''}.',
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.play_circle_outline),
            title: const Text('Started'),
            subtitle: Text(fmt(_start!)),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () async {
              final d = await _pick(_start!);
              if (d != null) setState(() => _start = d);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.stop_circle_outlined),
            title: const Text('Ended'),
            subtitle: Text(fmt(_end!)),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () async {
              final d = await _pick(_end!);
              if (d != null) setState(() => _end = d);
            },
          ),
          if (timeError != null)
            Text(timeError, style: TextStyle(color: theme.colorScheme.error)),
          const SizedBox(height: 8),
          TextField(
            controller: _notes,
            minLines: 2,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          if (!summary.canFinish)
            Text(
              'Tick at least one set to save this workout, or discard it.',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _saving || !summary.canFinish || timeError != null
                ? null
                : () => _save(session),
            child: const Text('Save workout'),
          ),
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: () => discardWorkout(context, ref, session.id),
            child: const Text('Discard workout'),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(value, style: theme.textTheme.titleMedium),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

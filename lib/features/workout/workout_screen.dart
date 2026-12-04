import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../core/services/screen_awake.dart';
import '../../core/widgets/elapsed_text.dart';
import '../../data/providers.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units.dart';
import '../../domain/workout/workout.dart';
import '../../domain/workout/workout_logic.dart';
import 'exercise_card.dart';
import 'rest_timer_bar.dart';
import 'workout_actions.dart';

/// The Workout tab: the live workout if one is running, otherwise a start
/// screen. A workout in progress reappears here after the app is killed.
class WorkoutScreen extends ConsumerWidget {
  const WorkoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeWorkoutIdProvider);
    return switch (active) {
      AsyncData(value: final String id) => ActiveWorkoutView(workoutId: id),
      AsyncData() => const _StartView(),
      AsyncError(:final error) => Scaffold(body: Center(child: Text('$error'))),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _StartView extends ConsumerWidget {
  const _StartView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Workout')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.fitness_center,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(240, 52)),
                onPressed: () async {
                  // Ask for notification permission up front so the first
                  // rest timer can alert you.
                  await ref.read(restAlertsProvider).prepare();
                  await ref.read(workoutRepositoryProvider).startEmpty();
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start empty workout'),
              ),
              const SizedBox(height: 16),
              Text(
                'Starting from a routine arrives in M3.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Menu { reorder, notes, discard }

class ActiveWorkoutView extends ConsumerStatefulWidget {
  const ActiveWorkoutView({super.key, required this.workoutId});

  final String workoutId;

  @override
  ConsumerState<ActiveWorkoutView> createState() => _ActiveWorkoutViewState();
}

class _ActiveWorkoutViewState extends ConsumerState<ActiveWorkoutView> {
  @override
  void initState() {
    super.initState();
    keepScreenOn(true);
  }

  @override
  void dispose() {
    keepScreenOn(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(workoutSessionProvider(widget.workoutId));
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final session = async.value;
    if (session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final slots = supersetColorSlots(session);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: () => renameWorkout(context, ref, session),
          child: Text(session.name, overflow: TextOverflow.ellipsis),
        ),
        actions: [
          FilledButton(
            onPressed: () => context.go(AppRoutes.finishWorkout),
            child: const Text('Finish'),
          ),
          PopupMenuButton<_Menu>(
            tooltip: 'Workout options',
            onSelected: (m) => switch (m) {
              _Menu.reorder => reorderExercises(context, ref, session),
              _Menu.notes => editWorkoutNotes(context, ref, session),
              _Menu.discard => discardWorkout(context, ref, session.id),
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _Menu.reorder,
                child: Text('Reorder exercises'),
              ),
              const PopupMenuItem(
                value: _Menu.notes,
                child: Text('Workout notes'),
              ),
              PopupMenuItem(
                value: _Menu.discard,
                child: Text(
                  'Discard workout',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: const RestTimerBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _StatsHeader(session: session, unit: settings.unit),
          if (session.notes != null)
            ListTile(
              dense: true,
              leading: const Icon(Icons.notes),
              title: Text(session.notes!),
              onTap: () => editWorkoutNotes(context, ref, session),
            ),
          if (session.exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 48, 32, 16),
              child: Text(
                'Add your first exercise to start logging.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          for (final e in session.exercises)
            ExerciseCard(
              key: ValueKey(e.id),
              session: session,
              entry: e,
              settings: settings,
              supersetSlot: e.supersetGroup == null
                  ? null
                  : slots[e.supersetGroup],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => addExercises(context, ref, session.id),
              icon: const Icon(Icons.add),
              label: const Text('Add exercises'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsHeader extends StatelessWidget {
  const _StatsHeader({required this.session, required this.unit});

  final WorkoutSession session;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget stat(String label, Widget value) => Expanded(
      child: Column(
        children: [
          DefaultTextStyle(style: theme.textTheme.titleLarge!, child: value),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          stat('Duration', ElapsedText(since: session.startedAt)),
          stat(
            'Volume',
            Text(formatWeight(workoutVolumeKg(session), unit, withUnit: true)),
          ),
          stat('Sets', Text('${completedSetCount(session)}')),
        ],
      ),
    );
  }
}

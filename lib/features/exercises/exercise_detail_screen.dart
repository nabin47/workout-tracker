import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../data/providers.dart';
import '../../domain/exercise/exercise.dart';

class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  Future<void> _setArchived(
    BuildContext context,
    WidgetRef ref,
    Exercise e,
    bool archived,
  ) async {
    await ref.read(exerciseRepositoryProvider).setArchived(e.id, archived);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          archived ? 'Archived "${e.name}"' : 'Restored "${e.name}"',
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () =>
              ref.read(exerciseRepositoryProvider).setArchived(e.id, !archived),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(exerciseByIdProvider(exerciseId));
    final exercise = async.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(exercise?.name ?? ''),
        actions: [
          if (exercise != null && exercise.isCustom) ...[
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.go(AppRoutes.editExercise(exercise.id)),
            ),
            PopupMenuButton<bool>(
              onSelected: (archive) =>
                  _setArchived(context, ref, exercise, archive),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: !exercise.archived,
                  child: Text(exercise.archived ? 'Restore' : 'Archive'),
                ),
              ],
            ),
          ],
        ],
      ),
      body: switch (async) {
        AsyncData(value: null) => const Center(
          child: Text('This exercise no longer exists.'),
        ),
        AsyncData(value: final Exercise e) => _Details(exercise: e),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final e = exercise;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (e.imageAsset != null)
          AspectRatio(
            aspectRatio: 3 / 2,
            child: Image.asset(
              e.imageAsset!,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        if (e.archived)
          MaterialBanner(
            content: const Text(
              'Archived: hidden from the library. Its history is kept.',
            ),
            actions: const [SizedBox.shrink()],
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.adjust, size: 18),
                label: Text(e.primaryMuscle.label),
              ),
              for (final m in e.secondaryMuscles)
                Chip(
                  label: Text(m.label),
                  visualDensity: VisualDensity.compact,
                ),
              Chip(
                avatar: const Icon(Icons.fitness_center, size: 18),
                label: Text(e.equipment.label),
              ),
              Chip(
                avatar: const Icon(Icons.straighten, size: 18),
                label: Text(e.type.label),
              ),
            ],
          ),
        ),
        if (e.notes != null) ...[
          _SectionTitle('Notes'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(e.notes!, style: theme.textTheme.bodyLarge),
          ),
        ],
        if (e.instructions.isNotEmpty) ...[
          _SectionTitle('How to do it'),
          for (var i = 0; i < e.instructions.length; i++)
            ListTile(
              dense: true,
              leading: CircleAvatar(radius: 12, child: Text('${i + 1}')),
              title: Text(e.instructions[i], style: theme.textTheme.bodyMedium),
            ),
        ],
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'History, records and charts for this exercise arrive in M4.',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

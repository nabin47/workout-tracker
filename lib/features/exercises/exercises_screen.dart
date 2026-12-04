import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../core/widgets/multi_select_sheet.dart';
import '../../data/providers.dart';
import '../../domain/exercise/equipment.dart';
import '../../domain/exercise/exercise.dart';
import '../../domain/exercise/exercise_search.dart';
import '../../domain/exercise/muscle_group.dart';
import 'exercise_labels.dart';
import 'exercise_thumb.dart';

class ExercisesScreen extends ConsumerStatefulWidget {
  const ExercisesScreen({super.key});

  @override
  ConsumerState<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends ConsumerState<ExercisesScreen> {
  final _search = TextEditingController();
  var _query = const ExerciseQuery();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(ExerciseQuery q) => setState(() => _query = q);

  ExerciseQuery _copy({
    String? text,
    Set<MuscleGroup>? muscles,
    Set<Equipment>? equipment,
    bool? archived,
  }) => ExerciseQuery(
    text: text ?? _query.text,
    muscles: muscles ?? _query.muscles,
    equipment: equipment ?? _query.equipment,
    archived: archived ?? _query.archived,
  );

  Future<void> _pickMuscles() async {
    final picked = await showMultiSelectSheet(
      context: context,
      title: 'Primary muscle',
      options: MuscleGroup.values,
      label: (m) => m.label,
      selected: _query.muscles,
    );
    if (picked != null) _setQuery(_copy(muscles: picked));
  }

  Future<void> _pickEquipment() async {
    final picked = await showMultiSelectSheet(
      context: context,
      title: 'Equipment',
      options: Equipment.values,
      label: (e) => e.label,
      selected: _query.equipment,
    );
    if (picked != null) _setQuery(_copy(equipment: picked));
  }

  @override
  Widget build(BuildContext context) {
    final exercises = ref.watch(exercisesProvider);
    final recentIds = ref.watch(recentExerciseIdsProvider).value ?? const [];
    final archived = _query.archived;

    return Scaffold(
      appBar: AppBar(
        title: Text(archived ? 'Archived exercises' : 'Exercises'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (_) => _setQuery(_copy(archived: !archived)),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'archived',
                child: Text(archived ? 'Show active' : 'Show archived'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: archived
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.newExercise),
              icon: const Icon(Icons.add),
              label: const Text('Custom'),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search exercises',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          _setQuery(_copy(text: ''));
                        },
                      ),
              ),
              onChanged: (t) => _setQuery(_copy(text: t)),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                _FilterButton(
                  label: 'Muscle',
                  count: _query.muscles.length,
                  onPressed: _pickMuscles,
                ),
                const SizedBox(width: 8),
                _FilterButton(
                  label: 'Equipment',
                  count: _query.equipment.length,
                  onPressed: _pickEquipment,
                ),
                if (_query.muscles.isNotEmpty || _query.equipment.isNotEmpty)
                  TextButton(
                    onPressed: () => _setQuery(
                      _copy(muscles: const {}, equipment: const {}),
                    ),
                    child: const Text('Clear filters'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: exercises.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Could not load: $e')),
              data: (all) => _ExerciseList(
                results: searchExercises(all, _query),
                recentIds: _query.isEmpty && !archived ? recentIds : const [],
                emptyMessage: archived ? 'No archived exercises.' : 'No exercises match. Try another word or clear the filters.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.count,
    required this.onPressed,
  });

  final String label;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(count == 0 ? label : '$label ($count)'),
      selected: count > 0,
      onSelected: (_) => onPressed(),
      avatar: count > 0 ? null : const Icon(Icons.arrow_drop_down),
    );
  }
}

sealed class _Item {}

class _Header extends _Item {
  _Header(this.title);
  final String title;
}

class _Row extends _Item {
  _Row(this.exercise);
  final Exercise exercise;
}

class _ExerciseList extends StatelessWidget {
  const _ExerciseList({
    required this.results,
    required this.recentIds,
    required this.emptyMessage,
  });

  final List<Exercise> results;
  final List<String> recentIds;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(emptyMessage, textAlign: TextAlign.center),
        ),
      );
    }
    final split = splitRecent(results, recentIds);
    final items = <_Item>[
      if (split.recent.isNotEmpty) ...[
        _Header('Recently used'),
        for (final e in split.recent) _Row(e),
        _Header('All exercises'),
      ],
      for (final e in split.others) _Row(e),
    ];

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88), // room for the FAB
      itemCount: items.length,
      itemBuilder: (context, i) => switch (items[i]) {
        _Header(:final title) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
          ),
        ),
        _Row(:final exercise) => ListTile(
          leading: ExerciseThumb(exercise: exercise),
          title: Text(exercise.name),
          subtitle: Text(exerciseSubtitle(exercise)),
          onTap: () => context.go(AppRoutes.exercise(exercise.id)),
        ),
      },
    );
  }
}

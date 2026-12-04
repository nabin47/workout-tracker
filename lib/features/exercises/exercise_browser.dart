import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/multi_select_sheet.dart';
import '../../data/providers.dart';
import '../../domain/exercise/equipment.dart';
import '../../domain/exercise/exercise.dart';
import '../../domain/exercise/exercise_search.dart';
import '../../domain/exercise/muscle_group.dart';
import 'exercise_labels.dart';
import 'exercise_thumb.dart';

/// Search box, filters and the exercise list. Used by the Exercises tab
/// and by the workout's exercise picker.
class ExerciseBrowser extends ConsumerStatefulWidget {
  const ExerciseBrowser({
    super.key,
    required this.onTap,
    this.archived = false,
    this.selectedIds = const {},
  });

  final void Function(Exercise exercise) onTap;

  /// Show archived exercises instead of active ones.
  final bool archived;

  /// Ticked rows (picker mode).
  final Set<String> selectedIds;

  @override
  ConsumerState<ExerciseBrowser> createState() => _ExerciseBrowserState();
}

class _ExerciseBrowserState extends ConsumerState<ExerciseBrowser> {
  final _search = TextEditingController();
  var _text = '';
  var _muscles = <MuscleGroup>{};
  var _equipment = <Equipment>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  ExerciseQuery get _query => ExerciseQuery(
    text: _text,
    muscles: _muscles,
    equipment: _equipment,
    archived: widget.archived,
  );

  Future<void> _pickMuscles() async {
    final picked = await showMultiSelectSheet(
      context: context,
      title: 'Primary muscle',
      options: MuscleGroup.values,
      label: (m) => m.label,
      selected: _muscles,
    );
    if (picked != null) setState(() => _muscles = picked);
  }

  Future<void> _pickEquipment() async {
    final picked = await showMultiSelectSheet(
      context: context,
      title: 'Equipment',
      options: Equipment.values,
      label: (e) => e.label,
      selected: _equipment,
    );
    if (picked != null) setState(() => _equipment = picked);
  }

  @override
  Widget build(BuildContext context) {
    final exercises = ref.watch(exercisesProvider);
    final recentIds = ref.watch(recentExerciseIdsProvider).value ?? const [];
    final query = _query;

    return Column(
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
              suffixIcon: _text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _search.clear();
                        setState(() => _text = '');
                      },
                    ),
            ),
            onChanged: (t) => setState(() => _text = t),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              _FilterButton(
                label: 'Muscle',
                count: _muscles.length,
                onPressed: _pickMuscles,
              ),
              const SizedBox(width: 8),
              _FilterButton(
                label: 'Equipment',
                count: _equipment.length,
                onPressed: _pickEquipment,
              ),
              if (_muscles.isNotEmpty || _equipment.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() {
                    _muscles = {};
                    _equipment = {};
                  }),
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
              results: searchExercises(all, query),
              recentIds: query.isEmpty && !widget.archived
                  ? recentIds
                  : const [],
              selectedIds: widget.selectedIds,
              onTap: widget.onTap,
              emptyMessage: widget.archived ? 'No archived exercises.' : 'No exercises match. Try another word or clear the filters.',
            ),
          ),
        ),
      ],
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
    required this.selectedIds,
    required this.onTap,
    required this.emptyMessage,
  });

  final List<Exercise> results;
  final List<String> recentIds;
  final Set<String> selectedIds;
  final void Function(Exercise) onTap;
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
          selected: selectedIds.contains(exercise.id),
          trailing: selectedIds.contains(exercise.id)
              ? const Icon(Icons.check_circle)
              : null,
          onTap: () => onTap(exercise),
        ),
      },
    );
  }
}

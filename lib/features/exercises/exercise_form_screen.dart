import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/exercise/equipment.dart';
import '../../domain/exercise/exercise_draft.dart';
import '../../domain/exercise/exercise_type.dart';
import '../../domain/exercise/muscle_group.dart';

/// Create a custom exercise, or edit one when [exerciseId] is given.
class ExerciseFormScreen extends ConsumerStatefulWidget {
  const ExerciseFormScreen({super.key, this.exerciseId});

  final String? exerciseId;

  @override
  ConsumerState<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends ConsumerState<ExerciseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _notes = TextEditingController();
  var _type = ExerciseType.weightReps;
  var _equipment = Equipment.barbell;
  var _primary = MuscleGroup.chest;
  final _secondary = <MuscleGroup>{};
  var _loading = false;
  var _saving = false;

  bool get _editing => widget.exerciseId != null;

  @override
  void initState() {
    super.initState();
    if (_editing) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final e = await ref
        .read(exerciseRepositoryProvider)
        .getById(widget.exerciseId!);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (e == null) return;
      _name.text = e.name;
      _notes.text = e.notes ?? '';
      _type = e.type;
      _equipment = e.equipment;
      _primary = e.primaryMuscle;
      _secondary.addAll(e.secondaryMuscles);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final draft = ExerciseDraft(
      name: _name.text,
      type: _type,
      equipment: _equipment,
      primaryMuscle: _primary,
      secondaryMuscles: _secondary.toList(),
      notes: _notes.text,
    );
    final repo = ref.read(exerciseRepositoryProvider);
    try {
      if (_editing) {
        await repo.updateCustom(widget.exerciseId!, draft);
      } else {
        await repo.createCustom(draft);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved "${draft.normalized().name}"')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(exercisesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit exercise' : 'New exercise'),
        actions: [
          TextButton(
            onPressed: _loading || _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _name,
                    autofocus: !_editing,
                    textCapitalization: TextCapitalization.words,
                    maxLength: ExerciseDraft.maxNameLength,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => validateExerciseName(
                      v ?? '',
                      all,
                      editingId: widget.exerciseId,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<ExerciseType>(
                    initialValue: _type,
                    decoration: const InputDecoration(
                      labelText: 'What you log',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final t in ExerciseType.values)
                        DropdownMenuItem(value: t, child: Text(t.label)),
                    ],
                    onChanged: (t) => setState(() => _type = t!),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<Equipment>(
                    initialValue: _equipment,
                    decoration: const InputDecoration(
                      labelText: 'Equipment',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final e in Equipment.values)
                        DropdownMenuItem(value: e, child: Text(e.label)),
                    ],
                    onChanged: (e) => setState(() => _equipment = e!),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<MuscleGroup>(
                    initialValue: _primary,
                    decoration: const InputDecoration(
                      labelText: 'Primary muscle',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final m in MuscleGroup.values)
                        DropdownMenuItem(value: m, child: Text(m.label)),
                    ],
                    onChanged: (m) => setState(() {
                      _primary = m!;
                      _secondary.remove(m);
                    }),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Secondary muscles',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in MuscleGroup.values)
                        if (m != _primary)
                          FilterChip(
                            label: Text(m.label),
                            selected: _secondary.contains(m),
                            onSelected: (on) => setState(
                              () =>
                                  on ? _secondary.add(m) : _secondary.remove(m),
                            ),
                          ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText: 'Setup, cues, machine settings…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

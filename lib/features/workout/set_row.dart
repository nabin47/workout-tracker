import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/exercise/exercise_type.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units.dart';
import '../../domain/workout/set_format.dart';
import '../../domain/workout/set_type.dart';
import '../../domain/workout/workout.dart';
import 'workout_actions.dart';

/// Width of the fixed columns, shared with the header row.
const kSetColumnWidth = 40.0;
const kRpeColumnWidth = 44.0;
const kCheckColumnWidth = 44.0;

/// Which value inputs an exercise type shows, in order.
enum SetField { weight, reps, duration, distance }

List<SetField> fieldsFor(ExerciseType type) => switch (type) {
  ExerciseType.weightReps ||
  ExerciseType.weightedBodyweight ||
  ExerciseType.assistedBodyweight => const [SetField.weight, SetField.reps],
  ExerciseType.bodyweightReps || ExerciseType.repsOnly => const [SetField.reps],
  ExerciseType.duration => const [SetField.duration],
  ExerciseType.distanceDuration => const [SetField.distance, SetField.duration],
  ExerciseType.weightDistance => const [SetField.weight, SetField.distance],
};

/// Column title for a field, e.g. "kg", "+lb", "-kg", "Reps", "km".
String fieldTitle(SetField f, ExerciseType type, WeightUnit unit) =>
    switch (f) {
      SetField.weight => switch (type) {
        ExerciseType.weightedBodyweight => '+${unit.symbol}',
        ExerciseType.assistedBodyweight => '-${unit.symbol}',
        _ => unit.symbol,
      },
      SetField.reps => 'Reps',
      SetField.duration => 'Time',
      SetField.distance => distanceSymbol(type),
    };

bool showsRpe(ExerciseType type, AppSettings settings) =>
    settings.showRpe && type.hasReps;

class SetRow extends ConsumerWidget {
  const SetRow({
    super.key,
    required this.session,
    required this.entry,
    required this.set,
    required this.label,
    required this.previous,
    required this.settings,
  });

  final WorkoutSession session;
  final WorkoutExerciseEntry entry;
  final WorkoutSetEntry set;
  final String label;
  final PreviousSet? previous;
  final AppSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(workoutRepositoryProvider);
    final type = entry.exercise.type;
    final unit = settings.unit;
    final scheme = Theme.of(context).colorScheme;
    final prev = previous;

    Widget cell(SetField f) {
      String text, hint;
      TextInputType keyboard;
      List<TextInputFormatter> formatters;
      void Function(String) onChanged;
      switch (f) {
        case SetField.weight:
          text = set.weightKg == null ? '' : formatWeight(set.weightKg!, unit);
          hint = prev?.values.weightKg == null
              ? '0'
              : formatWeight(prev!.values.weightKg!, unit);
          keyboard = const TextInputType.numberWithOptions(decimal: true);
          formatters = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
          onChanged = (t) {
            if (t.trim().isEmpty) {
              repo.setWeight(set.id, null);
            } else if (parseWeightInput(t) case final v?) {
              repo.setWeight(set.id, kgFrom(unit, v));
            }
          };
        case SetField.reps:
          text = set.reps?.toString() ?? '';
          hint = prev?.values.reps?.toString() ?? '0';
          keyboard = TextInputType.number;
          formatters = [FilteringTextInputFormatter.digitsOnly];
          onChanged = (t) => repo.setReps(set.id, parseRepsInput(t));
        case SetField.duration:
          text = set.durationS == null ? '' : formatDuration(set.durationS!);
          hint = prev?.values.durationS == null
              ? '0:00'
              : formatDuration(prev!.values.durationS!);
          keyboard = TextInputType.datetime;
          formatters = [FilteringTextInputFormatter.allow(RegExp(r'[0-9:]'))];
          onChanged = (t) {
            if (t.trim().isEmpty) {
              repo.setDuration(set.id, null);
            } else if (parseDurationInput(t) case final v?) {
              repo.setDuration(set.id, v);
            }
          };
        case SetField.distance:
          text = set.distanceM == null
              ? ''
              : formatNumber(distanceFromMetres(type, set.distanceM!));
          hint = prev?.values.distanceM == null
              ? '0'
              : formatNumber(distanceFromMetres(type, prev!.values.distanceM!));
          keyboard = const TextInputType.numberWithOptions(decimal: true);
          formatters = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
          onChanged = (t) {
            if (t.trim().isEmpty) {
              repo.setDistance(set.id, null);
            } else if (parseWeightInput(t) case final v?) {
              repo.setDistance(set.id, distanceToMetres(type, v));
            }
          };
      }
      return Expanded(
        flex: 2,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: SetInputCell(
            text: text,
            hint: hint,
            keyboardType: keyboard,
            inputFormatters: formatters,
            onChanged: onChanged,
            semanticLabel: '${fieldTitle(f, type, unit)}, set $label',
          ),
        ),
      );
    }

    return Container(
      color: set.isCompleted
          ? scheme.primaryContainer.withValues(alpha: 0.45)
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: kSetColumnWidth,
            child: _SetTypeButton(
              label: label,
              type: set.type,
              onType: (t) => repo.setSetType(set.id, t),
              onDelete: () => repo.deleteSet(set.id),
            ),
          ),
          Expanded(
            flex: 3,
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: prev == null
                  ? null
                  : () => repo.fillSet(set.id, prev.values),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  prev == null
                      ? '–'
                      : formatSetCompact(type, prev.values, unit),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          ),
          for (final f in fieldsFor(type)) cell(f),
          if (showsRpe(type, settings))
            SizedBox(
              width: kRpeColumnWidth,
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(40, 40),
                ),
                onPressed: () async {
                  final rpe = await _pickRpe(context, set.rpe);
                  if (rpe != null) {
                    await repo.setRpe(set.id, rpe < 0 ? null : rpe);
                  }
                },
                child: Text(
                  set.rpe == null ? 'RPE' : formatNumber(set.rpe!),
                  style: set.rpe == null
                      ? TextStyle(fontSize: 11, color: scheme.outline)
                      : null,
                ),
              ),
            ),
          SizedBox(
            width: kCheckColumnWidth,
            child: IconButton(
              tooltip: set.isCompleted
                  ? 'Untick set $label'
                  : 'Complete set $label',
              isSelected: set.isCompleted,
              icon: const Icon(Icons.check_box_outline_blank),
              selectedIcon: Icon(Icons.check_box, color: scheme.primary),
              onPressed: () => toggleSet(
                context,
                ref,
                session: session,
                entry: entry,
                set: set,
                previous: previous,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// RPE 6–10 in half steps. Returns -1 to clear, null if dismissed.
Future<double?> _pickRpe(BuildContext context, double? current) {
  const values = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0];
  return showModalBottomSheet<double>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('RPE', style: Theme.of(context).textTheme.titleMedium),
            const Text('10 = nothing left · 9 = 1 more rep · 8 = 2 more'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in values)
                  ChoiceChip(
                    label: Text(formatNumber(v)),
                    selected: current == v,
                    onSelected: (_) => Navigator.pop(context, v),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context, -1.0),
              child: const Text('Clear'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SetTypeButton extends StatelessWidget {
  const _SetTypeButton({
    required this.label,
    required this.type,
    required this.onType,
    required this.onDelete,
  });

  final String label;
  final SetType type;
  final void Function(SetType) onType;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (type) {
      SetType.warmup => Colors.orange.shade700,
      SetType.drop => scheme.tertiary,
      SetType.failure => scheme.error,
      SetType.normal => scheme.onSurface,
    };
    return PopupMenuButton<Object>(
      tooltip: 'Set type',
      onSelected: (v) => v is SetType ? onType(v) : onDelete(),
      itemBuilder: (_) => [
        for (final t in SetType.values)
          CheckedPopupMenuItem(
            value: t,
            checked: t == type,
            child: Text(t.label),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'delete', child: Text('Delete set')),
      ],
      child: SizedBox(
        height: 44,
        child: Center(
          child: Text(
            label,
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ),
      ),
    );
  }
}

/// A compact text field that saves on every change. It only takes outside
/// updates (e.g. "copy previous") while not being edited, so the database
/// echo never fights your typing.
class SetInputCell extends StatefulWidget {
  const SetInputCell({
    super.key,
    required this.text,
    required this.hint,
    required this.keyboardType,
    required this.inputFormatters,
    required this.onChanged,
    required this.semanticLabel,
  });

  final String text;
  final String hint;
  final TextInputType keyboardType;
  final List<TextInputFormatter> inputFormatters;
  final void Function(String) onChanged;
  final String semanticLabel;

  @override
  State<SetInputCell> createState() => _SetInputCellState();
}

class _SetInputCellState extends State<SetInputCell> {
  late final _controller = TextEditingController(text: widget.text);
  final _focus = FocusNode();

  @override
  void didUpdateWidget(SetInputCell old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _controller.text != widget.text) {
      _controller.text = widget.text;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        keyboardType: widget.keyboardType,
        inputFormatters: widget.inputFormatters,
        textAlign: TextAlign.center,
        textInputAction: TextInputAction.next,
        onChanged: widget.onChanged,
        onTapOutside: (_) => _focus.unfocus(),
        decoration: InputDecoration(
          hintText: widget.hint,
          isDense: true,
          filled: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

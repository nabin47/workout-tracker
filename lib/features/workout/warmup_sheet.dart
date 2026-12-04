import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/exercise/equipment.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units.dart';
import '../../domain/workout/plates.dart';
import '../../domain/workout/warmup.dart';
import '../../domain/workout/workout.dart';

Future<void> showWarmupSheet(
  BuildContext context, {
  required WorkoutExerciseEntry entry,
  double? workingKg,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: WarmupSheet(entry: entry, workingKg: workingKg),
  ),
);

/// Suggests warm-up sets for the weight you're working up to, and adds them
/// in front of your sets.
class WarmupSheet extends ConsumerStatefulWidget {
  const WarmupSheet({super.key, required this.entry, this.workingKg});

  final WorkoutExerciseEntry entry;
  final double? workingKg;

  @override
  ConsumerState<WarmupSheet> createState() => _WarmupSheetState();
}

class _WarmupSheetState extends ConsumerState<WarmupSheet> {
  TextEditingController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  bool get _usesBar => widget.entry.exercise.equipment == Equipment.barbell;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final unit = settings.unit;
    _controller ??= TextEditingController(
      text: widget.workingKg == null
          ? ''
          : formatWeight(widget.workingKg!, unit),
    );
    final value = parseWeightInput(_controller!.text);
    // Without a bar, round to 2.5 kg or 5 lb.
    final step = unit == WeightUnit.kg ? 2.5 : lbToKg(5);
    final sets = value == null
        ? const <WarmupSet>[]
        : warmupSets(
            workingKg: kgFrom(unit, value),
            startKg: _usesBar ? settings.barWeightKg : 0,
            roundDown: _usesBar
                ? (kg) => calculatePlates(
                    targetKg: kg,
                    barKg: settings.barWeightKg,
                    plates: settings.plates,
                  ).below.totalKg
                : (kg) => roundDownTo(kg, step),
          );
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Warm-up sets', style: theme.textTheme.titleLarge),
            Text(widget.entry.exercise.name, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: widget.workingKg == null,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: InputDecoration(
                labelText: 'Working weight',
                suffixText: unit.symbol,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            if (value != null && sets.isEmpty)
              const Text('No warm-up needed for this weight.'),
            for (final s in sets)
              ListTile(
                dense: true,
                leading: const Text(
                  'W',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                title: Text(
                  '${formatWeight(s.weightKg, unit, withUnit: true)} × ${s.reps}',
                ),
              ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: sets.isEmpty
                  ? null
                  : () async {
                      await ref
                          .read(workoutRepositoryProvider)
                          .addWarmups(widget.entry.id, sets);
                      if (context.mounted) Navigator.pop(context);
                    },
              child: Text(
                'Add ${sets.length} warm-up ${sets.length == 1 ? 'set' : 'sets'}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

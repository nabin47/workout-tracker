import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units.dart';
import '../../domain/workout/plates.dart';

Future<void> showPlateCalculator(BuildContext context, {double? initialKg}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: PlateCalculatorSheet(initialKg: initialKg),
      ),
    );

class PlateCalculatorSheet extends ConsumerStatefulWidget {
  const PlateCalculatorSheet({super.key, this.initialKg});

  final double? initialKg;

  @override
  ConsumerState<PlateCalculatorSheet> createState() =>
      _PlateCalculatorSheetState();
}

class _PlateCalculatorSheetState extends ConsumerState<PlateCalculatorSheet> {
  TextEditingController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final unit = settings.unit;
    _controller ??= TextEditingController(
      text: widget.initialKg == null
          ? ''
          : formatWeight(widget.initialKg!, unit),
    );
    final value = parseWeightInput(_controller!.text);
    final result = value == null
        ? null
        : calculatePlates(
            targetKg: kgFrom(unit, value),
            barKg: settings.barWeightKg,
            plates: settings.plates,
          );
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Plate calculator', style: theme.textTheme.titleLarge),
            Text(
              'Bar ${formatWeight(settings.barWeightKg, unit, withUnit: true)} · '
              'your plates from Settings',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: widget.initialKg == null,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: InputDecoration(
                labelText: 'Total weight',
                suffixText: unit.symbol,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            if (result != null) _ResultView(result: result, unit: unit),
          ],
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.result, required this.unit});

  final PlateResult result;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String w(double kg) => formatWeight(kg, unit, withUnit: true);

    Widget load(PlateLoad l, String title) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        if (l.perSideKg.isEmpty)
          const Text('Just the bar')
        else ...[
          Text('Each side:', style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in l.perSideKg)
                Chip(
                  label: Text(formatWeight(p, unit)),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ],
    );

    return switch (result.status) {
      PlateStatus.belowBar => Text(
        'That is lighter than the bar (${w(result.below.totalKg)}).',
        style: TextStyle(color: theme.colorScheme.error),
      ),
      PlateStatus.exact => load(result.below, w(result.below.totalKg)),
      PlateStatus.approximate => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "Can't make exactly ${w(result.targetKg)} with your plates.",
            style: TextStyle(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 12),
          load(result.below, 'Closest below: ${w(result.below.totalKg)}'),
          if (result.above != null) ...[
            const SizedBox(height: 12),
            load(result.above!, 'Closest above: ${w(result.above!.totalKg)}'),
          ],
        ],
      ),
    };
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/number_input_dialog.dart';
import '../../data/providers.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units.dart';

/// The plates you own, used by the plate calculator (M2).
class PlateInventoryScreen extends ConsumerWidget {
  const PlateInventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final unit = settings.unit;
    void save(AppSettings s) => ref.read(settingsRepositoryProvider).save(s);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plates'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (_) => save(
              settings.copyWith(plates: AppSettings.defaultPlatesFor(unit)),
            ),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'reset',
                child: Text('Reset to standard ${unit.symbol} plates'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add plate'),
        onPressed: () async {
          final value = await showNumberInputDialog(
            context: context,
            title: 'Plate weight',
            suffix: unit.symbol,
            max: unit == WeightUnit.kg ? 50 : 100,
            confirmLabel: 'Add',
          );
          if (value != null && value > 0) {
            save(settings.withPlateAdded(kgFrom(unit, value), 2));
          }
        },
      ),
      body: settings.plates.isEmpty
          ? const Center(child: Text('No plates. Add the ones you own.'))
          : ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('Counted in pairs: one plate for each side.'),
                ),
                for (final p in settings.plates)
                  ListTile(
                    leading: const Icon(Icons.album),
                    title: Text(formatWeight(p.weightKg, unit, withUnit: true)),
                    subtitle: Text(
                      '${p.pairs} ${p.pairs == 1 ? 'pair' : 'pairs'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'One pair fewer',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: p.pairs <= 1
                              ? null
                              : () => save(
                                  settings.withPlatePairs(
                                    p.weightKg,
                                    p.pairs - 1,
                                  ),
                                ),
                        ),
                        IconButton(
                          tooltip: 'One pair more',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: p.pairs >= AppSettings.maxPairs
                              ? null
                              : () => save(
                                  settings.withPlatePairs(
                                    p.weightKg,
                                    p.pairs + 1,
                                  ),
                                ),
                        ),
                        IconButton(
                          tooltip: 'Remove plate',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () =>
                              save(settings.withoutPlate(p.weightKg)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

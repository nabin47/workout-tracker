import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../core/widgets/number_input_dialog.dart';
import '../../data/providers.dart';
import '../../domain/duration_format.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units.dart';

const _restOptions = [30, 45, 60, 75, 90, 105, 120, 150, 180, 210, 240, 300];

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final unit = settings.unit;
    void save(AppSettings s) => ref.read(settingsRepositoryProvider).save(s);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _Section('Units'),
          ListTile(
            title: const Text('Weight unit'),
            subtitle: const Text('Everything is stored in kg; this is display'),
            trailing: SegmentedButton<WeightUnit>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
              ],
              selected: {unit},
              onSelectionChanged: (s) => save(settings.withUnit(s.single)),
            ),
          ),
          const _Section('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<AppThemeMode>(
              segments: const [
                ButtonSegment(
                  value: AppThemeMode.system,
                  label: Text('System'),
                  icon: Icon(Icons.brightness_auto),
                ),
                ButtonSegment(
                  value: AppThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode),
                ),
                ButtonSegment(
                  value: AppThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode),
                ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) =>
                  save(settings.copyWith(themeMode: s.single)),
            ),
          ),
          const _Section('Workout'),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Default rest timer'),
            subtitle: const Text('Exercises can override this later'),
            trailing: Text(formatMinSec(settings.defaultRestSeconds)),
            onTap: () async {
              final picked = await showModalBottomSheet<int>(
                context: context,
                showDragHandle: true,
                builder: (context) => SafeArea(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final s in _restOptions)
                        ListTile(
                          title: Text(formatMinSec(s)),
                          trailing: s == settings.defaultRestSeconds
                              ? const Icon(Icons.check)
                              : null,
                          onTap: () => Navigator.pop(context, s),
                        ),
                    ],
                  ),
                ),
              );
              if (picked != null) {
                save(settings.copyWith(defaultRestSeconds: picked));
              }
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.speed),
            title: const Text('Log RPE'),
            subtitle: const Text('Rate of perceived exertion, 6 to 10'),
            value: settings.showRpe,
            onChanged: (on) => save(settings.copyWith(showRpe: on)),
          ),
          const _Section('Equipment'),
          ListTile(
            leading: const Icon(Icons.horizontal_rule),
            title: const Text('Bar weight'),
            trailing: Text(
              formatWeight(settings.barWeightKg, unit, withUnit: true),
            ),
            onTap: () async {
              final value = await showNumberInputDialog(
                context: context,
                title: 'Bar weight',
                suffix: unit.symbol,
                initial: kgTo(unit, settings.barWeightKg),
                max: unit == WeightUnit.kg ? 100 : 220,
              );
              if (value != null) {
                save(settings.copyWith(barWeightKg: kgFrom(unit, value)));
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.album_outlined),
            title: const Text('Plates'),
            subtitle: Text(
              settings.plates.isEmpty
                  ? 'None'
                  : '${settings.plates.map((p) => formatWeight(p.weightKg, unit)).join(', ')} ${unit.symbol}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(AppRoutes.plates),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(color: Theme.of(context).colorScheme.primary),
    ),
  );
}

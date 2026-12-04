import 'dart:convert';

import '../units.dart';

enum AppThemeMode { system, light, dark }

/// Plates you own of one size, counted in pairs (one per bar side).
class PlateStock {
  const PlateStock({required this.weightKg, required this.pairs});

  final double weightKg;
  final int pairs;

  PlateStock copyWith({double? weightKg, int? pairs}) => PlateStock(
    weightKg: weightKg ?? this.weightKg,
    pairs: pairs ?? this.pairs,
  );

  @override
  bool operator ==(Object other) =>
      other is PlateStock &&
      (other.weightKg - weightKg).abs() < 1e-6 &&
      other.pairs == pairs;

  @override
  int get hashCode => Object.hash((weightKg * 1000).round(), pairs);

  @override
  String toString() => 'PlateStock($weightKg kg × $pairs pairs)';
}

/// User preferences. Stored as key/value strings in the settings table.
class AppSettings {
  const AppSettings({
    this.unit = WeightUnit.kg,
    this.themeMode = AppThemeMode.system,
    this.defaultRestSeconds = 120,
    this.barWeightKg = 20,
    this.plates = defaultKgPlates,
    this.showRpe = true,
  });

  final WeightUnit unit;
  final AppThemeMode themeMode;
  final int defaultRestSeconds;
  final double barWeightKg;

  /// Sorted heaviest first.
  final List<PlateStock> plates;

  /// Show the RPE column when logging sets.
  final bool showRpe;

  static const minRestSeconds = 15;
  static const maxRestSeconds = 600;

  static const defaultKgPlates = [
    PlateStock(weightKg: 25, pairs: 4),
    PlateStock(weightKg: 20, pairs: 4),
    PlateStock(weightKg: 15, pairs: 4),
    PlateStock(weightKg: 10, pairs: 4),
    PlateStock(weightKg: 5, pairs: 4),
    PlateStock(weightKg: 2.5, pairs: 4),
    PlateStock(weightKg: 1.25, pairs: 4),
  ];

  static final defaultLbPlates = [
    for (final lb in [45.0, 35.0, 25.0, 10.0, 5.0, 2.5])
      PlateStock(weightKg: lbToKg(lb), pairs: 4),
  ];

  static const defaultKgBar = 20.0;
  static final defaultLbBar = lbToKg(45);

  static List<PlateStock> defaultPlatesFor(WeightUnit unit) =>
      unit == WeightUnit.kg ? defaultKgPlates : defaultLbPlates;

  static double defaultBarFor(WeightUnit unit) =>
      unit == WeightUnit.kg ? defaultKgBar : defaultLbBar;

  AppSettings copyWith({
    WeightUnit? unit,
    AppThemeMode? themeMode,
    int? defaultRestSeconds,
    double? barWeightKg,
    List<PlateStock>? plates,
    bool? showRpe,
  }) => AppSettings(
    unit: unit ?? this.unit,
    themeMode: themeMode ?? this.themeMode,
    defaultRestSeconds: defaultRestSeconds ?? this.defaultRestSeconds,
    barWeightKg: barWeightKg ?? this.barWeightKg,
    plates: plates != null ? sortPlates(plates) : this.plates,
    showRpe: showRpe ?? this.showRpe,
  );

  /// Switches the display unit. If the bar and plates are still the old
  /// unit's defaults, they switch to the new unit's defaults (a 20 kg bar
  /// becomes a 45 lb bar); anything you customised is kept as is.
  AppSettings withUnit(WeightUnit newUnit) {
    if (newUnit == unit) return this;
    final barIsDefault = (barWeightKg - defaultBarFor(unit)).abs() < 1e-6;
    final platesAreDefault = _listEquals(plates, defaultPlatesFor(unit));
    return AppSettings(
      unit: newUnit,
      themeMode: themeMode,
      defaultRestSeconds: defaultRestSeconds,
      barWeightKg: barIsDefault ? defaultBarFor(newUnit) : barWeightKg,
      plates: platesAreDefault ? defaultPlatesFor(newUnit) : plates,
      showRpe: showRpe,
    );
  }

  static const maxPairs = 50;

  /// Adds [pairs] of a plate size; merges with an existing size.
  AppSettings withPlateAdded(double weightKg, int pairs) {
    final existing = _indexOfPlate(weightKg);
    if (existing == -1) {
      return copyWith(
        plates: [
          ...plates,
          PlateStock(weightKg: weightKg, pairs: pairs.clamp(1, maxPairs)),
        ],
      );
    }
    return withPlatePairs(weightKg, plates[existing].pairs + pairs);
  }

  /// Sets how many pairs of a plate size you own (1 to [maxPairs]).
  AppSettings withPlatePairs(double weightKg, int pairs) {
    final i = _indexOfPlate(weightKg);
    if (i == -1) return this;
    final updated = [...plates];
    updated[i] = updated[i].copyWith(pairs: pairs.clamp(1, maxPairs));
    return copyWith(plates: updated);
  }

  AppSettings withoutPlate(double weightKg) => copyWith(
    plates: [
      for (final p in plates)
        if ((p.weightKg - weightKg).abs() >= 1e-6) p,
    ],
  );

  int _indexOfPlate(double weightKg) =>
      plates.indexWhere((p) => (p.weightKg - weightKg).abs() < 1e-6);

  static List<PlateStock> sortPlates(List<PlateStock> plates) =>
      [...plates]..sort((a, b) => b.weightKg.compareTo(a.weightKg));

  // Storage keys. Never rename: they live in users' databases.
  static const kUnit = 'unit';
  static const kThemeMode = 'theme_mode';
  static const kDefaultRest = 'default_rest_seconds';
  static const kBarWeight = 'bar_weight_kg';
  static const kPlates = 'plates';
  static const kShowRpe = 'show_rpe';

  Map<String, String> toMap() => {
    kUnit: unit.name,
    kThemeMode: themeMode.name,
    kDefaultRest: '$defaultRestSeconds',
    kBarWeight: '$barWeightKg',
    kPlates: jsonEncode([
      for (final p in plates) {'kg': p.weightKg, 'pairs': p.pairs},
    ]),
    kShowRpe: '$showRpe',
  };

  /// Reads stored values. Missing or corrupt values fall back to defaults
  /// so one bad row can never stop the app from opening.
  factory AppSettings.fromMap(Map<String, String> map) {
    const d = AppSettings();
    final unit = WeightUnit.fromName(map[kUnit] ?? d.unit.name);
    final theme = AppThemeMode.values.firstWhere(
      (t) => t.name == map[kThemeMode],
      orElse: () => d.themeMode,
    );
    final rest = int.tryParse(map[kDefaultRest] ?? '');
    final bar = double.tryParse(map[kBarWeight] ?? '');
    return AppSettings(
      unit: unit,
      themeMode: theme,
      defaultRestSeconds: rest == null
          ? d.defaultRestSeconds
          : rest.clamp(minRestSeconds, maxRestSeconds),
      barWeightKg: bar == null || bar < 0 ? defaultBarFor(unit) : bar,
      plates: _parsePlates(map[kPlates]) ?? defaultPlatesFor(unit),
      showRpe: map[kShowRpe] != 'false',
    );
  }

  static List<PlateStock>? _parsePlates(String? raw) {
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List;
      return sortPlates([
        for (final item in list)
          PlateStock(
            weightKg: (item['kg'] as num).toDouble(),
            pairs: (item['pairs'] as num).toInt(),
          ),
      ]);
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.unit == unit &&
      other.themeMode == themeMode &&
      other.defaultRestSeconds == defaultRestSeconds &&
      (other.barWeightKg - barWeightKg).abs() < 1e-6 &&
      other.showRpe == showRpe &&
      _listEquals(other.plates, plates);

  @override
  int get hashCode => Object.hash(
    unit,
    themeMode,
    defaultRestSeconds,
    (barWeightKg * 1000).round(),
    Object.hashAll(plates),
    showRpe,
  );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

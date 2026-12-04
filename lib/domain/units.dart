/// Weight units. Weights are always stored in kg; lb is display only.
enum WeightUnit {
  kg('kg'),
  lb('lb');

  const WeightUnit(this.symbol);

  final String symbol;

  static WeightUnit fromName(String name) =>
      values.firstWhere((u) => u.name == name, orElse: () => kg);
}

/// Exact by definition (international avoirdupois pound).
const double kgPerLb = 0.45359237;

double kgToLb(double kg) => kg / kgPerLb;

double lbToKg(double lb) => lb * kgPerLb;

/// Converts a stored kg value into [unit] for display.
double kgTo(WeightUnit unit, double kg) =>
    unit == WeightUnit.kg ? kg : kgToLb(kg);

/// Converts a value the user entered in [unit] into kg for storage.
double kgFrom(WeightUnit unit, double value) =>
    unit == WeightUnit.kg ? value : lbToKg(value);

/// Formats a stored kg value in [unit]: at most 2 decimals, no trailing
/// zeros. 20 kg → "20", 20.41166 kg in lb → "45".
String formatWeight(double kg, WeightUnit unit, {bool withUnit = false}) {
  final text = formatNumber(kgTo(unit, kg));
  return withUnit ? '$text ${unit.symbol}' : text;
}

/// Up to 2 decimals without trailing zeros: 2.50 → "2.5", 20.0 → "20".
String formatNumber(double value) {
  var s = value.toStringAsFixed(2);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s == '-0' ? '0' : s;
}

/// Parses a typed number, accepting a comma decimal separator ("2,5").
/// Returns null for empty, invalid, negative or non-finite input.
double? parseWeightInput(String input) {
  final value = double.tryParse(input.trim().replaceAll(',', '.'));
  if (value == null || !value.isFinite || value < 0) return null;
  return value;
}

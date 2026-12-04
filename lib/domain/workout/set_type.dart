/// Kind of set. The enum `name` is stored in workout_sets.set_type.
enum SetType {
  normal('Normal', ''),
  warmup('Warm-up', 'W'),
  drop('Drop set', 'D'),
  failure('Failure', 'F');

  const SetType(this.label, this.short);

  final String label;

  /// Letter shown in place of the set number ('' = numbered).
  final String short;

  static SetType fromName(String name) =>
      values.firstWhere((t) => t.name == name, orElse: () => normal);
}

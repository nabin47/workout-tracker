/// Muscle groups used across the app (library filters, muscle volume and
/// the body heatmap later). The enum `name` is what the database stores, so
/// never rename a value without a migration.
enum MuscleGroup {
  chest('Chest'),
  shoulders('Shoulders'),
  biceps('Biceps'),
  triceps('Triceps'),
  forearms('Forearms'),
  lats('Lats'),
  upperBack('Upper back'),
  traps('Traps'),
  lowerBack('Lower back'),
  abs('Abs'),
  glutes('Glutes'),
  quads('Quads'),
  hamstrings('Hamstrings'),
  adductors('Adductors'),
  abductors('Abductors'),
  calves('Calves'),
  neck('Neck'),
  cardio('Cardio'),
  fullBody('Full body'),
  other('Other');

  const MuscleGroup(this.label);

  final String label;

  static MuscleGroup fromName(String name) =>
      values.firstWhere((m) => m.name == name, orElse: () => other);
}

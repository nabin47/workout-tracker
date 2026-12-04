/// Equipment an exercise needs. The enum `name` is stored in the database.
enum Equipment {
  barbell('Barbell'),
  dumbbell('Dumbbell'),
  machine('Machine'),
  cable('Cable'),
  kettlebell('Kettlebell'),
  ezBar('EZ bar'),
  band('Band'),
  bodyweight('Bodyweight'),
  medicineBall('Medicine ball'),
  exerciseBall('Exercise ball'),
  foamRoller('Foam roller'),
  other('Other');

  const Equipment(this.label);

  final String label;

  static Equipment fromName(String name) =>
      values.firstWhere((e) => e.name == name, orElse: () => other);
}

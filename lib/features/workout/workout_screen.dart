import 'package:material_ui/material_ui.dart';

import '../shell/placeholder_page.dart';

class WorkoutScreen extends StatelessWidget {
  const WorkoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Workout',
      icon: Icons.fitness_center,
      message: 'Start a workout here. Live logging arrives in M2.',
    );
  }
}

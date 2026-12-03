import 'package:material_ui/material_ui.dart';

import '../shell/placeholder_page.dart';

class ExercisesScreen extends StatelessWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Exercises',
      icon: Icons.menu_book,
      message: 'The exercise library arrives in M1.',
    );
  }
}

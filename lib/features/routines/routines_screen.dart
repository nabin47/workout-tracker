import 'package:material_ui/material_ui.dart';

import '../shell/placeholder_page.dart';

class RoutinesScreen extends StatelessWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Routines',
      icon: Icons.list_alt,
      message: 'Your routines will live here. Coming in M3.',
    );
  }
}

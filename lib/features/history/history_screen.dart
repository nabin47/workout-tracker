import 'package:material_ui/material_ui.dart';

import '../shell/placeholder_page.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'History',
      icon: Icons.history,
      message: 'Finished workouts will show up here. Coming in M4.',
    );
  }
}

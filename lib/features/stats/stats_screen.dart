import 'package:material_ui/material_ui.dart';

import '../shell/placeholder_page.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Profile & Stats',
      icon: Icons.insights,
      message: 'Charts, records and measurements arrive in M4 and M5.',
    );
  }
}

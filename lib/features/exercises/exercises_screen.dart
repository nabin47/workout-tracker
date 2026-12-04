import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import 'exercise_browser.dart';

class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key});

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  var _archived = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_archived ? 'Archived exercises' : 'Exercises'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (_) => setState(() => _archived = !_archived),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'archived',
                child: Text(_archived ? 'Show active' : 'Show archived'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: _archived
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.newExercise),
              icon: const Icon(Icons.add),
              label: const Text('Custom'),
            ),
      body: ExerciseBrowser(
        // A new key resets search and filters when switching views.
        key: ValueKey(_archived),
        archived: _archived,
        onTap: (e) => context.go(AppRoutes.exercise(e.id)),
      ),
    );
  }
}

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../exercises/exercise_browser.dart';

/// Picks exercises for a workout. Returns the chosen ids (in the order
/// tapped) via the route result, or null when cancelled.
class ExercisePickerScreen extends StatefulWidget {
  const ExercisePickerScreen({super.key, this.multiple = true});

  /// false: replace mode, the first tap returns.
  final bool multiple;

  @override
  State<ExercisePickerScreen> createState() => _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends State<ExercisePickerScreen> {
  final _picked = <String>[];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.multiple ? 'Add exercises' : 'Replace with'),
        actions: [
          if (widget.multiple)
            TextButton(
              onPressed: _picked.isEmpty ? null : () => context.pop(_picked),
              child: Text(_picked.isEmpty ? 'Add' : 'Add (${_picked.length})'),
            ),
        ],
      ),
      body: ExerciseBrowser(
        selectedIds: _picked.toSet(),
        onTap: (e) {
          if (!widget.multiple) {
            context.pop([e.id]);
            return;
          }
          setState(
            () => _picked.contains(e.id)
                ? _picked.remove(e.id)
                : _picked.add(e.id),
          );
        },
      ),
    );
  }
}

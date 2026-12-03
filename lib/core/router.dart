import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/exercises/exercises_screen.dart';
import '../features/history/history_screen.dart';
import '../features/routines/routines_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/stats/stats_screen.dart';
import '../features/workout/workout_screen.dart';

/// Top-level paths, one per bottom-navigation tab.
abstract final class AppRoutes {
  static const workout = '/workout';
  static const routines = '/routines';
  static const exercises = '/exercises';
  static const history = '/history';
  static const stats = '/stats';
}

GoRouter buildRouter({String initialLocation = AppRoutes.workout}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      // Each tab keeps its own navigation stack, so switching tabs does not
      // lose your place (important once the live workout screen exists).
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          _branch(AppRoutes.workout, const WorkoutScreen()),
          _branch(AppRoutes.routines, const RoutinesScreen()),
          _branch(AppRoutes.exercises, const ExercisesScreen()),
          _branch(AppRoutes.history, const HistoryScreen()),
          _branch(AppRoutes.stats, const StatsScreen()),
        ],
      ),
    ],
  );
}

StatefulShellBranch _branch(String path, Widget child) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (context, state) => child)],
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = buildRouter();
  ref.onDispose(router.dispose);
  return router;
});

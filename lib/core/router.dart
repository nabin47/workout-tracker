import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/exercises/exercise_detail_screen.dart';
import '../features/exercises/exercise_form_screen.dart';
import '../features/exercises/exercises_screen.dart';
import '../features/history/history_screen.dart';
import '../features/routines/routines_screen.dart';
import '../features/settings/plate_inventory_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/stats/stats_screen.dart';
import '../features/workout/exercise_picker_screen.dart';
import '../features/workout/finish_workout_screen.dart';
import '../features/workout/workout_screen.dart';

/// Paths used for navigation. Keep all route strings here.
abstract final class AppRoutes {
  static const workout = '/workout';
  static const addExercises = '/workout/add';
  static const replaceExercise = '/workout/replace';
  static const finishWorkout = '/workout/finish';
  static const routines = '/routines';
  static const exercises = '/exercises';
  static const newExercise = '/exercises/new';
  static String exercise(String id) => '/exercises/$id';
  static String editExercise(String id) => '/exercises/$id/edit';
  static const history = '/history';
  static const stats = '/stats';
  static const settings = '/stats/settings';
  static const plates = '/stats/settings/plates';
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
          _branch(
            AppRoutes.workout,
            const WorkoutScreen(),
            routes: [
              GoRoute(
                path: 'add',
                builder: (context, state) => const ExercisePickerScreen(),
              ),
              GoRoute(
                path: 'replace',
                builder: (context, state) =>
                    const ExercisePickerScreen(multiple: false),
              ),
              GoRoute(
                path: 'finish',
                builder: (context, state) => const FinishWorkoutScreen(),
              ),
            ],
          ),
          _branch(AppRoutes.routines, const RoutinesScreen()),
          _branch(
            AppRoutes.exercises,
            const ExercisesScreen(),
            routes: [
              // 'new' must come before ':id'.
              GoRoute(
                path: 'new',
                builder: (context, state) => const ExerciseFormScreen(),
              ),
              GoRoute(
                path: ':id',
                builder: (context, state) => ExerciseDetailScreen(
                  exerciseId: state.pathParameters['id']!,
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => ExerciseFormScreen(
                      exerciseId: state.pathParameters['id'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          _branch(AppRoutes.history, const HistoryScreen()),
          _branch(
            AppRoutes.stats,
            const StatsScreen(),
            routes: [
              GoRoute(
                path: 'settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'plates',
                    builder: (context, state) => const PlateInventoryScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

StatefulShellBranch _branch(
  String path,
  Widget child, {
  List<RouteBase> routes = const [],
}) {
  return StatefulShellBranch(
    routes: [
      GoRoute(path: path, builder: (context, state) => child, routes: routes),
    ],
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = buildRouter();
  ref.onDispose(router.dispose);
  return router;
});

import 'package:material_ui/material_ui.dart';

import '../../domain/exercise/exercise.dart';

/// Square exercise photo, or an icon when there is none.
class ExerciseThumb extends StatelessWidget {
  const ExerciseThumb({super.key, required this.exercise, this.size = 48});

  final Exercise exercise;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Container(
      width: size,
      height: size,
      color: scheme.secondaryContainer,
      child: Icon(
        Icons.fitness_center,
        size: size * 0.5,
        color: scheme.onSecondaryContainer,
      ),
    );
    final asset = exercise.imageAsset;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: asset == null
          ? fallback
          : Image.asset(
              asset,
              width: size,
              height: size,
              fit: BoxFit.cover,
              // Decode at thumbnail size: keeps scrolling smooth and memory low.
              cacheWidth: (size * dpr).round(),
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

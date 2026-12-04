import '../../domain/exercise/exercise.dart';

/// "Chest · Barbell" (plus "· Custom" for your own exercises).
String exerciseSubtitle(Exercise e) => [
  e.primaryMuscle.label,
  e.equipment.label,
  if (e.isCustom) 'Custom',
].join(' · ');

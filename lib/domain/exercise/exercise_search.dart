import 'equipment.dart';
import 'exercise.dart';
import 'muscle_group.dart';

/// What the user typed and picked in the exercise library.
class ExerciseQuery {
  const ExerciseQuery({
    this.text = '',
    this.muscles = const {},
    this.equipment = const {},
    this.archived = false,
  });

  final String text;

  /// Match exercises whose primary muscle is any of these. Empty = all.
  final Set<MuscleGroup> muscles;

  /// Match exercises using any of these. Empty = all.
  final Set<Equipment> equipment;

  /// false: only active exercises. true: only archived ones.
  final bool archived;

  bool get isEmpty =>
      text.trim().isEmpty && muscles.isEmpty && equipment.isEmpty;
}

/// Filters and ranks [all] for [query].
///
/// Every typed word must appear in the name. Hyphens and spaces are ignored
/// when matching, so "pullup" finds "Pull-Up". Names that start with the
/// query rank first, then names with a word starting with the first typed
/// word, then the rest; ties are alphabetical.
List<Exercise> searchExercises(List<Exercise> all, ExerciseQuery query) {
  final tokens = _words(query.text);
  final firstToken = tokens.isEmpty ? '' : tokens.first;
  final compactQuery = tokens.join();

  final scored = <(int, Exercise)>[];
  for (final e in all) {
    if (e.archived != query.archived) continue;
    if (query.muscles.isNotEmpty && !query.muscles.contains(e.primaryMuscle)) {
      continue;
    }
    if (query.equipment.isNotEmpty && !query.equipment.contains(e.equipment)) {
      continue;
    }
    if (tokens.isEmpty) {
      scored.add((0, e));
      continue;
    }
    final words = _words(e.name);
    final compactName = words.join();
    final matches = tokens.every(
      (t) => compactName.contains(t) || words.any((w) => w.contains(t)),
    );
    if (!matches) continue;
    final rank = compactName.startsWith(compactQuery)
        ? 0
        : words.any((w) => w.startsWith(firstToken))
        ? 1
        : 2;
    scored.add((rank, e));
  }

  scored.sort((a, b) {
    final byRank = a.$1.compareTo(b.$1);
    if (byRank != 0) return byRank;
    return a.$2.name.toLowerCase().compareTo(b.$2.name.toLowerCase());
  });
  return [for (final s in scored) s.$2];
}

/// Splits [results] into recently used exercises (in [recentIds] order, at
/// most [limit]) and everything else (order kept).
({List<Exercise> recent, List<Exercise> others}) splitRecent(
  List<Exercise> results,
  List<String> recentIds, {
  int limit = 8,
}) {
  final byId = {for (final e in results) e.id: e};
  final recent = <Exercise>[];
  for (final id in recentIds) {
    final e = byId[id];
    if (e != null) recent.add(e);
    if (recent.length == limit) break;
  }
  final recentSet = recent.map((e) => e.id).toSet();
  return (
    recent: recent,
    others: [
      for (final e in results)
        if (!recentSet.contains(e.id)) e,
    ],
  );
}

List<String> _words(String s) => s
    .toLowerCase()
    .split(RegExp(r'[^a-z0-9]+'))
    .where((w) => w.isNotEmpty)
    .toList();

import '../database/app_database.dart';

/// A running rest timer.
class RestTimerState {
  const RestTimerState({
    required this.endsAt,
    required this.totalSeconds,
    required this.label,
  });

  /// UTC.
  final DateTime endsAt;
  final int totalSeconds;

  /// What comes next, e.g. the exercise name.
  final String label;

  int remainingSeconds(DateTime now) {
    final ms = endsAt.difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  RestTimerState copyWith({DateTime? endsAt, int? totalSeconds}) =>
      RestTimerState(
        endsAt: endsAt ?? this.endsAt,
        totalSeconds: totalSeconds ?? this.totalSeconds,
        label: label,
      );
}

/// Keeps the rest timer in the settings table so it survives the app being
/// killed: reopening shows the same countdown.
class RestTimerStore {
  RestTimerStore(this._db);

  final AppDatabase _db;

  static const _kEndsAt = 'rest_timer_ends_at';
  static const _kTotal = 'rest_timer_total_s';
  static const _kLabel = 'rest_timer_label';

  Future<RestTimerState?> load() async {
    final all = await _db.settingsDao.getAll();
    final endsAt = DateTime.tryParse(all[_kEndsAt] ?? '');
    final total = int.tryParse(all[_kTotal] ?? '');
    if (endsAt == null || total == null) return null;
    return RestTimerState(
      endsAt: endsAt.toUtc(),
      totalSeconds: total,
      label: all[_kLabel] ?? '',
    );
  }

  Future<void> save(RestTimerState s) => _db.settingsDao.setAll({
    _kEndsAt: s.endsAt.toUtc().toIso8601String(),
    _kTotal: '${s.totalSeconds}',
    _kLabel: s.label,
  });

  Future<void> clear() => _db.settingsDao.setAll({_kEndsAt: '', _kTotal: ''});
}

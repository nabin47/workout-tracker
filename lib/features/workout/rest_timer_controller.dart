import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/rest_timer_store.dart';

/// The rest timer: null when not resting.
///
/// State is mirrored to the database (so it survives an app kill) and to
/// Android notifications (so it alerts with the phone locked).
class RestTimerController extends Notifier<RestTimerState?> {
  @override
  RestTimerState? build() {
    unawaited(_restore());
    return null;
  }

  DateTime _now() => ref.read(clockProvider)().toUtc();

  Future<void> _restore() async {
    final saved = await ref.read(restTimerStoreProvider).load();
    if (saved == null) return;
    if (saved.remainingSeconds(_now()) > 0) {
      state = saved;
    } else {
      await ref.read(restTimerStoreProvider).clear();
    }
  }

  Future<void> start(int seconds, String nextExercise) async {
    final s = RestTimerState(
      endsAt: _now().add(Duration(seconds: seconds)),
      totalSeconds: seconds,
      label: nextExercise,
    );
    state = s;
    await ref.read(restTimerStoreProvider).save(s);
    await ref
        .read(restAlertsProvider)
        .schedule(endsAt: s.endsAt, nextExercise: nextExercise);
  }

  /// Adds (or with a negative value removes) time. Ending at or below zero
  /// stops the timer.
  Future<void> adjust(int deltaSeconds) async {
    final s = state;
    if (s == null) return;
    final next = s.copyWith(
      endsAt: s.endsAt.add(Duration(seconds: deltaSeconds)),
      totalSeconds: (s.totalSeconds + deltaSeconds).clamp(1, 24 * 3600),
    );
    if (next.remainingSeconds(_now()) <= 0) return stop();
    state = next;
    await ref.read(restTimerStoreProvider).save(next);
    await ref
        .read(restAlertsProvider)
        .schedule(endsAt: next.endsAt, nextExercise: next.label);
  }

  /// Skips the rest, or clears it once it has run out.
  Future<void> stop() async {
    if (state == null) return;
    state = null;
    await ref.read(restTimerStoreProvider).clear();
    await ref.read(restAlertsProvider).cancel();
  }

  /// Called by the countdown when it reaches zero. The scheduled alert
  /// has already gone off, so only the in-app state is cleared.
  Future<void> expired() async {
    if (state == null) return;
    state = null;
    await ref.read(restTimerStoreProvider).clear();
  }
}

final restTimerProvider =
    NotifierProvider<RestTimerController, RestTimerState?>(
      RestTimerController.new,
    );

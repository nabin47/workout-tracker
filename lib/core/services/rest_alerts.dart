import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Tells you when rest is over, even with the phone locked or the app
/// killed. Implementations must never throw: a failed notification must
/// not break logging.
abstract class RestAlerts {
  /// Sets up and asks for notification permission (once per app run).
  Future<void> prepare();

  /// Shows the live countdown and schedules the "rest over" alert.
  Future<void> schedule({
    required DateTime endsAt,
    required String nextExercise,
  });

  Future<void> cancel();
}

/// Does nothing. Used in tests and when notifications are unavailable.
class SilentRestAlerts implements RestAlerts {
  const SilentRestAlerts();

  @override
  Future<void> prepare() async {}

  @override
  Future<void> schedule({
    required DateTime endsAt,
    required String nextExercise,
  }) async {}

  @override
  Future<void> cancel() async {}
}

/// Android notifications:
/// - an ongoing, silent notification with a live countdown (the system
///   draws the chronometer, so no background service is needed), removed
///   automatically when the rest ends;
/// - an alarm-style notification at the end time with sound and vibration,
///   scheduled with Android's alarm manager so it fires even if the app
///   has been killed.
class NotificationRestAlerts implements RestAlerts {
  NotificationRestAlerts([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _liveId = 4101;
  static const _doneId = 4102;
  static const _icon = 'ic_stat_rest';

  static const _live = AndroidNotificationDetails(
    'rest_timer_live',
    'Rest timer countdown',
    channelDescription: 'Shows the time left while you rest.',
    importance: Importance.low,
    priority: Priority.low,
    icon: _icon,
    ongoing: true,
    autoCancel: false,
    onlyAlertOnce: true,
    silent: true,
    playSound: false,
    enableVibration: false,
    showWhen: true,
    usesChronometer: true,
    chronometerCountDown: true,
  );

  static const _done = AndroidNotificationDetails(
    'rest_timer_done',
    'Rest timer finished',
    channelDescription: 'Sound and vibration when your rest is over.',
    importance: Importance.high,
    priority: Priority.high,
    icon: _icon,
    category: AndroidNotificationCategory.alarm,
    playSound: true,
    enableVibration: true,
    timeoutAfter: 60000,
  );

  Future<bool> _init() async {
    if (_ready) return true;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_icon),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Rest alerts unavailable: $e');
    }
    return _ready;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> prepare() async {
    if (!await _init()) return;
    try {
      await _android?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
  }

  @override
  Future<void> schedule({
    required DateTime endsAt,
    required String nextExercise,
  }) async {
    if (!await _init()) return;
    await cancel();
    final remaining = endsAt.difference(DateTime.now());
    if (remaining <= Duration.zero) return;
    final body = nextExercise.isEmpty ? null : 'Next: $nextExercise';
    try {
      await _plugin.show(
        id: _liveId,
        title: 'Resting',
        body: body,
        notificationDetails: NotificationDetails(
          android: _live.copyWithWhen(
            endsAt.millisecondsSinceEpoch,
            remaining.inMilliseconds,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Rest countdown notification failed: $e');
    }
    final at = tz.TZDateTime.from(endsAt.toUtc(), tz.UTC);
    for (final mode in [
      AndroidScheduleMode.exactAllowWhileIdle,
      // If exact alarms are not allowed, a slightly late alert beats none.
      AndroidScheduleMode.inexactAllowWhileIdle,
    ]) {
      try {
        await _plugin.zonedSchedule(
          id: _doneId,
          scheduledDate: at,
          notificationDetails: const NotificationDetails(android: _done),
          androidScheduleMode: mode,
          title: 'Rest over',
          body: nextExercise.isEmpty
              ? 'Time for your next set'
              : 'Time for your next set: $nextExercise',
        );
        return;
      } catch (e) {
        debugPrint('Scheduling rest alert ($mode) failed: $e');
      }
    }
  }

  @override
  Future<void> cancel() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _liveId);
      await _plugin.cancel(id: _doneId);
    } catch (e) {
      debugPrint('Cancelling rest alerts failed: $e');
    }
  }
}

extension on AndroidNotificationDetails {
  /// The same countdown details, ending at [whenMs] and removed after
  /// [timeoutMs] (when the rest is over).
  AndroidNotificationDetails copyWithWhen(int whenMs, int timeoutMs) =>
      AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: importance,
        priority: priority,
        icon: icon,
        ongoing: ongoing,
        autoCancel: autoCancel,
        onlyAlertOnce: onlyAlertOnce,
        silent: silent,
        playSound: playSound,
        enableVibration: enableVibration,
        showWhen: showWhen,
        usesChronometer: usesChronometer,
        chronometerCountDown: chronometerCountDown,
        when: whenMs,
        timeoutAfter: timeoutMs,
      );
}

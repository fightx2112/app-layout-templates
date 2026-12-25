import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';

class Reminder {
  const Reminder(this.date, this.title, this.body);
  final DateTime date;
  final String title;
  final String body;
}

/// A week before and a day before each unused credit ends, soonest first.
/// iOS keeps at most 64 pending notifications.
List<Reminder> planReminders(List<CreditCard> cards, DateTime now) {
  final today = day(now.year, now.month, now.day);
  final out = <Reminder>[];
  for (final due in dueList(cards, now)) {
    if (due.left <= 0) continue;
    for (final before in const [7, 1]) {
      final date = due.window.lastDay.subtract(Duration(days: before));
      if (!date.isAfter(today)) continue;
      out.add(
        Reminder(
          date,
          '\$${due.left.toStringAsFixed(0)} ${due.benefit.name} expires '
              '${before == 1 ? 'tomorrow' : 'in $before days'}',
          'Use it with ${due.card.name}.',
        ),
      );
    }
  }
  out.sort((a, b) => a.date.compareTo(b.date));
  return out.take(60).toList();
}

class Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> _queue = Future.value();

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  /// Replaces all scheduled reminders. Calls run one after another.
  Future<void> sync(List<CreditCard> cards, DateTime now) {
    if (!_supported || cards.isEmpty) return _queue;
    final plan = planReminders(cards, now);
    return _queue = _queue.then((_) => _replace(plan)).catchError((Object e) {
      debugPrint('Could not schedule reminders: $e');
    });
  }

  Future<void> _replace(List<Reminder> plan) async {
    await _init();
    await _plugin.cancelAll();
    var id = 0;
    for (final r in plan) {
      final when = tz.TZDateTime(
        tz.local,
        r.date.year,
        r.date.month,
        r.date.day,
        10,
      );
      if (when.isBefore(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        id: id++,
        title: r.title,
        body: r.body,
        scheduledDate: when,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('deadlines', 'Deadlines'),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}

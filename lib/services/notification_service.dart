import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/maintenance_item.dart';
import 'schedule_calculator.dart';

/// Schedules gentle local iOS reminders for upcoming maintenance tasks
/// without any backend or push server.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const int _maxScheduled = 48;
  static const int _baseNotifId = 2000;
  static const int _overdueSummaryId = 1999;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(iOS: darwinSettings),
      );
      _initialized = true;
    } catch (_) {
      // Safe no-op in widget tests or unsupported platforms.
    }
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      await init();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> syncReminders({
    required List<MaintenanceItem> items,
    required AppSettings settings,
  }) async {
    if (kIsWeb) return;
    try {
      await init();
      await _plugin.cancelAll();
      if (!settings.notificationsEnabled) return;

      final now = tz.TZDateTime.now(tz.local);
      final today = ScheduleCalculator.dateOnly(now);
      const details = NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      final candidates = <({tz.TZDateTime at, String title, String body})>[];
      var overdueCount = 0;

      for (final item in items) {
        final due = ScheduleCalculator.parseIsoDate(item.nextDueIso);
        if (due == null) continue;
        final remaining = ScheduleCalculator.daysBetween(today, due);
        if (remaining < 0) {
          overdueCount++;
          continue;
        }

        if (settings.preReminderDays > 0) {
          final preDate =
              due.subtract(Duration(days: settings.preReminderDays));
          final preAt = tz.TZDateTime(
            tz.local,
            preDate.year,
            preDate.month,
            preDate.day,
            settings.reminderHour,
          );
          if (preAt.isAfter(now)) {
            candidates.add((
              at: preAt,
              title: 'もうすぐ：${item.name}',
              body: 'あと${settings.preReminderDays}日で予定日です。消耗品の型番も確認できます。',
            ));
          }
        }

        final dueAt = tz.TZDateTime(
          tz.local,
          due.year,
          due.month,
          due.day,
          settings.reminderHour,
        );
        if (dueAt.isAfter(now)) {
          candidates.add((
            at: dueAt,
            title: '本日のお手入れ：${item.name}',
            body: '完了したら1タップで次回予定日を自動更新できます。',
          ));
        }
      }

      if (settings.overdueReminderEnabled && overdueCount > 0) {
        final tomorrow = today.add(const Duration(days: 1));
        final reNotifyAt = tz.TZDateTime(
          tz.local,
          tomorrow.year,
          tomorrow.month,
          tomorrow.day,
          settings.reminderHour,
        );
        if (reNotifyAt.isAfter(now)) {
          await _plugin.zonedSchedule(
            _overdueSummaryId,
            '期限を過ぎたお手入れがあります',
            '家メンテノートに$overdueCount件の要確認項目があります。',
            reNotifyAt,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }

      candidates.sort((a, b) => a.at.compareTo(b.at));
      final limit =
          candidates.length < _maxScheduled ? candidates.length : _maxScheduled;
      for (var i = 0; i < limit; i++) {
        final c = candidates[i];
        await _plugin.zonedSchedule(
          _baseNotifId + i,
          c.title,
          c.body,
          c.at,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (_) {
      // Never block user flows if notifications are unavailable or denied.
    }
  }
}

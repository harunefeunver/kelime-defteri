import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Günlük hatırlatma ve süre bitti bildirimi. Hata olursa uygulama bildirimsiz devam eder.
class Notify {
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _reminderId = 1, _timerId = 2;

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
      await _p.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notify'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Bildirim açılamadı: $e');
    }
  }

  static Future<bool> askPermission() async {
    if (!_ready) return false;
    try {
      final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (a != null) return await a.requestNotificationsPermission() ?? false;
      final i = _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await i?.requestPermissions(alert: true, sound: true) ?? false;
    } catch (_) {
      return false;
    }
  }

  static NotificationDetails _details(String id, String name) => NotificationDetails(
        android: AndroidNotificationDetails(id, name, importance: Importance.high, priority: Priority.high),
        iOS: const DarwinNotificationDetails(),
      );

  static Future<void> _schedule(int id, tz.TZDateTime at, String title, String body, NotificationDetails d, {bool daily = false}) async {
    if (!_ready) return;
    try {
      await _p.zonedSchedule(
        id: id, scheduledDate: at, title: title, body: body, notificationDetails: d,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: daily ? DateTimeComponents.time : null,
      );
    } catch (e) {
      debugPrint('Bildirim kurulamadı: $e');
    }
  }

  static Future<void> _cancel(int id) async {
    if (!_ready) return;
    try {
      await _p.cancel(id: id);
    } catch (_) {}
  }

  static Future<void> daily(bool on, int minute) async {
    await _cancel(_reminderId);
    if (!on || !_ready) return;
    final n = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, n.year, n.month, n.day, minute ~/ 60, minute % 60);
    if (!at.isAfter(n)) at = tz.TZDateTime(tz.local, n.year, n.month, n.day + 1, minute ~/ 60, minute % 60);
    await _schedule(_reminderId, at, 'İngilizce zamanı', 'Kelime tekrarıyla başla, 15 dakika yeter.',
        _details('reminder', 'Günlük hatırlatma'), daily: true);
  }

  static Future<void> timerEnd(int? seconds, [String title = '']) async {
    await _cancel(_timerId);
    if (seconds == null || seconds <= 0 || !_ready) return;
    await _schedule(_timerId, tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds)), 'Süre doldu', title,
        _details('timer', 'Sayaç'));
  }
}

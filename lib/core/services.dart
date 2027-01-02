import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

/// Cihazın kendi sesiyle İngilizce okuma.
class Speech {
  static final _tts = FlutterTts();
  static String? _accent;

  static Future<void> say(
    String text,
    String accent, {
    bool slow = false,
  }) async {
    try {
      if (_accent != accent) {
        if (Platform.isIOS) {
          // Telefon sessizdeyken de duyulsun.
          await _tts.setIosAudioCategory(
            IosTextToSpeechAudioCategory.playback,
            [IosTextToSpeechAudioCategoryOptions.duckOthers],
          );
        }
        await _tts.setLanguage(accent);
        _accent = accent;
      }
      await _tts.setSpeechRate(slow ? 0.3 : 0.47);
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS: $e');
    }
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Ses kaydı, ses oturumunu değiştirir; sonraki okumada yeniden kurulur.
  static void reset() => _accent = null;
}

class Reminder {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// İzin verilmezse false döner.
  static Future<bool> enable(int minuteOfDay) async {
    await _init();
    final ok = Platform.isIOS
        ? await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true)
        : await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission();
    if (ok != true) return false;
    final n = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(
      tz.local,
      n.year,
      n.month,
      n.day,
      minuteOfDay ~/ 60,
      minuteOfDay % 60,
    );
    if (!at.isAfter(n)) {
      at = tz.TZDateTime(
        tz.local,
        n.year,
        n.month,
        n.day + 1,
        at.hour,
        at.minute,
      );
    }
    await _plugin.zonedSchedule(
      id: 1,
      title: 'Kelime tekrarı zamanı',
      body: 'Az da olsa bugün çalış. Sadece tekrarlar bile yeter.',
      scheduledDate: at,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('daily', 'Günlük hatırlatma'),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    return true;
  }

  static Future<void> disable() async {
    await _init();
    await _plugin.cancel(id: 1);
  }
}

Future<bool> openUrl(String url) async {
  try {
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

/// Kayıtlar göreli adla saklanır: iOS uygulama klasörünün yolu güncellemede değişir.
Future<String> recordingPath(String file) async {
  final dir = Directory(
    p.join((await getApplicationDocumentsDirectory()).path, 'kayitlar'),
  );
  await dir.create(recursive: true);
  return p.join(dir.path, file);
}

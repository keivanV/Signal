import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:local_notifier/local_notifier.dart';

class Notify {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    try {
      if (!kIsWeb && Platform.isWindows) {
        await localNotifier.setup(
          appName: 'سیگنال',
          shortcutPolicy: ShortcutPolicy.ignore,
        );
        _ready = true;
        return;
      }
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(const InitializationSettings(android: android));
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  static Future<void> message({required String title, required String body, int id = 1}) async {
    if (!_ready) await init();
    try {
      if (!kIsWeb && Platform.isWindows) {
        await LocalNotification(title: title, body: body).show();
        return;
      }
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'signal_messages',
          'پیام‌ها',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(id, title, body, details);
    } catch (_) {}
  }
}

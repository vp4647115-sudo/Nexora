import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:share_plus/share_plus.dart';

class NativeServices {
  NativeServices._();
  static final NativeServices instance = NativeServices._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final FlutterTts _tts = FlutterTts();
  bool _notificationsInitialized = false;

  Future<void> initNotifications() async {
    if (_notificationsInitialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _notifications.initialize(settings);

    const noticesChannel = AndroidNotificationChannel(
      'nexora_notices',
      'NEXORA Notices & Tests',
      description:
          'Class notices, department announcements, and exam schedules.',
      importance: Importance.high,
    );
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(noticesChannel);
    await androidPlugin?.requestNotificationsPermission();
    _notificationsInitialized = true;
  }

  Future<void> showNoticeNotification({
    required String title,
    required String body,
  }) async {
    await initNotifications();
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'nexora_notices',
          'NEXORA Notices & Tests',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<void> speakText(String text) async {
    await _tts.setLanguage('en-IN');
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() => _tts.stop();

  Future<void> hapticLight() => HapticFeedback.lightImpact();

  Future<void> hapticSelection() => HapticFeedback.selectionClick();

  Future<void> shareText(String text, {String? subject}) {
    return SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}

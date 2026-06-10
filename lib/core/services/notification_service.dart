import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:ungdung_antam/core/constants/app_constants.dart';
import 'package:ungdung_antam/core/services/firebase_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static bool _localInitialized = false;

  final _messaging = FirebaseService.messaging;
  final _db = FirebaseService.firestore;

  static Future<void> initLocalNotifications() async {
    if (_localInitialized) return;

    tz_data.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: darwin);
    await _localNotifications.initialize(settings: settings);

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();
    _localInitialized = true;
  }

  static Future<void> scheduleMedicineNotification({
    required int id,
    required String medicineName,
    required int hour,
    required int minute,
  }) async {
    await initLocalNotifications();

    const androidDetails = AndroidNotificationDetails(
      'medicine_reminder_channel',
      'Nhac uong thuoc',
      channelDescription: 'Nhac lich uong thuoc hang ngay cho nguoi cao tuoi',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
    const darwinDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    final scheduled = _nextInstance(hour: hour, minute: minute);
    await _localNotifications.zonedSchedule(
      id: id,
      title: 'Den gio uong thuoc',
      body: 'Vui long uong $medicineName dung gio.',
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancelNotification(int id) async {
    await initLocalNotifications();
    await _localNotifications.cancel(id: id);
  }

  Future<void> initForUser(String uid) async {
    try {
      await initLocalNotifications();
      await _messaging.requestPermission(alert: true, badge: true, sound: true);
      final token = await _messaging.getToken();
      if (token == null) return;

      await _db.collection(AppConstants.devices).doc(uid).set({
        'uid': uid,
        'fcmToken': token,
        'platform': defaultTargetPlatform.name,
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      await _db.collection(AppConstants.users).doc(uid).set({
        'fcmToken': token,
      }, SetOptions(merge: true));
    } catch (_) {
      // Khong chan app neu thiet bi demo chua cap quyen thong bao.
    }
  }

  Future<void> markPushQueued(String alertId) async {
    // Client khong nen goi HTTP FCM server key. Cloud Function se doc co nay de gui push.
    await _db.collection(AppConstants.alerts).doc(alertId).set({
      'pushQueued': true,
      'pushQueuedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  static tz.TZDateTime _nextInstance({required int hour, required int minute}) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

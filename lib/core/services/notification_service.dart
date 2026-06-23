import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:ungdung_antam/core/constants/app_constants.dart';
import 'package:ungdung_antam/core/services/firebase_service.dart';
import 'package:ungdung_antam/presentation/elder/reminders/medication_reminder_popup.dart';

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
    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _handleNotificationTap,
    );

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
    String? dose,
    String? note,
    String? deviceId,
    String? medicationId,
    String? scheduledTime,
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
      body:
          'Vui long uong $medicineName${dose == null || dose.isEmpty ? '' : ' - $dose'} dung gio.',
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: jsonEncode({
        'type': 'medicine_reminder',
        'medicineName': medicineName,
        'dose': dose ?? '',
        'note': note ?? '',
        'deviceId': deviceId ?? '',
        'medicationId': medicationId ?? '',
        'scheduledTime': scheduledTime ?? _formatTime(hour, minute),
      }),
    );
  }

  static Future<void> scheduleAppointmentNotification({
    required int id,
    required String title,
    required DateTime appointmentTime,
    required Duration before,
    String? location,
  }) async {
    await initLocalNotifications();

    const androidDetails = AndroidNotificationDetails(
      'appointment_reminder_channel',
      'Nhac lich kham',
      channelDescription: 'Nhac lich kham benh cho nguoi cao tuoi',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
    const darwinDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    final scheduledDate = appointmentTime.subtract(before);
    if (scheduledDate.isBefore(DateTime.now())) return;

    await _localNotifications.zonedSchedule(
      id: id,
      title: 'Sap den lich kham',
      body:
          '$title${location == null || location.isEmpty ? '' : ' tai $location'}',
      scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<void> cancelNotification(int id) async {
    await initLocalNotifications();
    await _localNotifications.cancel(id: id);
  }

  static Future<void> syncElderRemindersFromFirestore(String deviceId) async {
    await initLocalNotifications();
    final db = FirebaseService.firestore;

    final medicines = await db
        .collection(AppConstants.medications)
        .where('device_id', isEqualTo: deviceId)
        .get();
    for (final doc in medicines.docs) {
      final data = doc.data();
      final time = _parseTime(data['time']);
      if (time == null) continue;
      final id = _stableNotificationId('med_${doc.id}');
      await scheduleMedicineNotification(
        id: id,
        medicineName: (data['pill_name'] ?? data['name'] ?? 'thuoc').toString(),
        dose: (data['dose'] ?? '').toString(),
        note: (data['note'] ?? '').toString(),
        deviceId: deviceId,
        medicationId: doc.id,
        scheduledTime: (data['time'] ?? '').toString(),
        hour: time.$1,
        minute: time.$2,
      );
    }

    final appointments = await db
        .collection(AppConstants.appointments)
        .where('device_id', isEqualTo: deviceId)
        .where('status', isEqualTo: 'upcoming')
        .get();
    for (final doc in appointments.docs) {
      final data = doc.data();
      final appointmentAt = data['appointment_at'];
      if (appointmentAt is! Timestamp) continue;
      final appointmentTime = appointmentAt.toDate();
      if (appointmentTime.isBefore(DateTime.now())) continue;

      final title = (data['title'] ?? 'Lich kham').toString();
      final location = (data['location'] ?? '').toString();
      final baseId = _stableNotificationId('appt_${doc.id}');
      await scheduleAppointmentNotification(
        id: baseId,
        title: title,
        appointmentTime: appointmentTime,
        before: const Duration(hours: 24),
        location: location,
      );
      await scheduleAppointmentNotification(
        id: baseId + 1,
        title: title,
        appointmentTime: appointmentTime,
        before: const Duration(hours: 2),
        location: location,
      );
    }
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

  static (int, int)? _parseTime(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(text);
    if (match == null) return null;
    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return (hour, minute);
  }

  static int _stableNotificationId(String value) {
    var hash = 0;
    for (final codeUnit in value.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  static String _formatTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  static void _handleNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;

    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      if (data['type'] != 'medicine_reminder') return;

      Get.to(
        () => ReminderScreen(
          medicineName: (data['medicineName'] ?? 'Thuốc').toString(),
          dose: (data['dose'] ?? '').toString(),
          note: (data['note'] ?? '').toString(),
          deviceId: (data['deviceId'] ?? '').toString(),
          medicationId: (data['medicationId'] ?? '').toString(),
          scheduledTime: (data['scheduledTime'] ?? '').toString(),
        ),
      );
    } catch (_) {
      // Payload hong thi bo qua, khong lam sap app khi nguoi dung bam thong bao.
    }
  }
}

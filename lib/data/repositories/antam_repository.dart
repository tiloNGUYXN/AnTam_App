import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ungdung_antam/core/constants/app_constants.dart';
import 'package:ungdung_antam/core/services/firebase_service.dart';
import 'package:ungdung_antam/core/services/notification_service.dart';
import 'package:ungdung_antam/core/utils/date_time_utils.dart';
import 'package:ungdung_antam/core/utils/geo_utils.dart';
import 'package:ungdung_antam/core/utils/risk_engine.dart';
import 'package:ungdung_antam/data/models/alert_model.dart';
import 'package:ungdung_antam/data/models/app_user.dart';
import 'package:ungdung_antam/data/models/family_model.dart';
import 'package:ungdung_antam/data/models/health_record.dart';
import 'package:ungdung_antam/data/models/medication_model.dart';
import 'package:ungdung_antam/data/models/safe_zone.dart';
import 'package:ungdung_antam/data/models/sos_event.dart';

class AntamRepository {
  AntamRepository({NotificationService? notificationService})
    : _notificationService = notificationService ?? NotificationService();

  final FirebaseFirestore _db = FirebaseService.firestore;
  final NotificationService _notificationService;

  Stream<AppUser?> watchUser(String uid) {
    return _db
        .collection(AppConstants.users)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }

  Stream<List<AppUser>> watchUsers() {
    return _db
        .collection(AppConstants.users)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(AppUser.fromDoc).toList());
  }

  Stream<List<FamilyModel>> watchCaregiverFamilies(String caregiverId) {
    return _db
        .collection(AppConstants.families)
        .where('caregiverIds', arrayContains: caregiverId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(FamilyModel.fromDoc).toList());
  }

  Stream<FamilyModel?> watchFamily(String familyId) {
    return _db
        .collection(AppConstants.families)
        .doc(familyId)
        .snapshots()
        .map((doc) => doc.exists ? FamilyModel.fromDoc(doc) : null);
  }

  Stream<List<AppUser>> watchEldersForCaregiver(String caregiverId) {
    return watchCaregiverFamilies(caregiverId).asyncMap((families) async {
      final elderIds = families
          .map((e) => e.elderId)
          .where((id) => id.isNotEmpty);
      final elders = <AppUser>[];
      for (final id in elderIds) {
        final doc = await _db.collection(AppConstants.users).doc(id).get();
        if (doc.exists) elders.add(AppUser.fromDoc(doc));
      }
      return elders;
    });
  }

  Future<String> createFamilyPairing(AppUser elder) async {
    final existing = await _db
        .collection(AppConstants.families)
        .where('elderId', isEqualTo: elder.id)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      final family = FamilyModel.fromDoc(existing.docs.first);
      return family.pairingCode;
    }

    final code = await _uniquePairingCode();
    final familyRef = _db.collection(AppConstants.families).doc();
    final family = FamilyModel(
      id: familyRef.id,
      elderId: elder.id,
      caregiverIds: const [],
      pairingCode: code,
      name: 'Gia dinh ${elder.fullName}',
    );

    final batch = _db.batch();
    batch.set(familyRef, family.toMap());
    batch.update(_db.collection(AppConstants.users).doc(elder.id), {
      'familyId': familyRef.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return code;
  }

  Future<FamilyModel> linkCaregiverWithCode({
    required String caregiverId,
    required String pairingCode,
  }) async {
    final query = await _db
        .collection(AppConstants.families)
        .where('pairingCode', isEqualTo: pairingCode)
        .limit(1)
        .get();
    if (query.docs.isEmpty) {
      throw Exception('Ma lien ket khong ton tai');
    }
    final family = FamilyModel.fromDoc(query.docs.first);
    final batch = _db.batch();
    batch.update(query.docs.first.reference, {
      'caregiverIds': FieldValue.arrayUnion([caregiverId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection(AppConstants.users).doc(caregiverId), {
      'familyId': family.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return family;
  }

  Stream<List<HealthRecord>> watchHealthRecords(
    String elderId, {
    int limit = 30,
  }) {
    return _db
        .collection(AppConstants.healthRecords)
        .where('elderId', isEqualTo: elderId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(HealthRecord.fromDoc).toList());
  }

  Stream<HealthRecord?> watchLatestHealthRecord(String elderId) {
    return watchHealthRecords(
      elderId,
      limit: 1,
    ).map((records) => records.isEmpty ? null : records.first);
  }

  Future<void> addHealthRecord(HealthRecord input) async {
    final assessment = RiskEngine.evaluate(input);
    final record = input.copyWith(
      riskLevel: assessment.riskLevel,
      riskScore: assessment.riskScore,
      alertMessage: assessment.alertMessage,
    );
    final ref = await _db
        .collection(AppConstants.healthRecords)
        .add(record.toMap(useServerTime: input.createdAt == null));

    if (assessment.shouldCreateAlert) {
      await _createAlert(
        familyId: record.familyId,
        elderId: record.elderId,
        type: AppConstants.alertHealthRisk,
        level: assessment.level,
        title: assessment.level == AppConstants.levelEmergency
            ? 'Cap cuu suc khoe'
            : 'Canh bao suc khoe',
        message: '${assessment.alertMessage} Ban ghi: ${ref.id}',
      );
    }
  }

  Future<void> simulateDeviceRecord({
    required AppUser elder,
    required String familyId,
  }) async {
    final random = Random();
    final emergency = random.nextInt(5) == 0;
    final record = HealthRecord(
      id: '',
      elderId: elder.id,
      familyId: familyId,
      systolic: emergency ? 185 : 115 + random.nextInt(35),
      diastolic: emergency ? 121 : 70 + random.nextInt(25),
      heartRate: emergency ? 136 : 65 + random.nextInt(45),
      spo2: emergency ? 90 : 94 + random.nextInt(6),
      bloodSugar: 4.8 + random.nextDouble() * 4,
      weight: 55 + random.nextDouble() * 8,
      source: 'device_simulator',
      riskLevel: AppConstants.levelNormal,
      createdBy: 'device_simulator',
    );
    await addHealthRecord(record);
  }

  Future<void> createSos({
    required AppUser elder,
    required String familyId,
    required String type,
    Position? position,
  }) async {
    final sosRef = _db.collection(AppConstants.sosEvents).doc();
    final sos = SosEvent(
      id: sosRef.id,
      familyId: familyId,
      elderId: elder.id,
      type: type,
      status: 'waiting',
      latitude: position?.latitude,
      longitude: position?.longitude,
    );
    await sosRef.set(sos.toMap());

    await _createAlert(
      familyId: familyId,
      elderId: elder.id,
      type: type == AppConstants.alertFallDetected
          ? AppConstants.alertFallDetected
          : AppConstants.alertSos,
      level: AppConstants.levelEmergency,
      title: type == AppConstants.alertFallDetected
          ? 'Phat hien te nga'
          : 'SOS khan cap',
      message: '${elder.fullName} can ho tro ngay lap tuc.',
      latitude: position?.latitude,
      longitude: position?.longitude,
    );
  }

  Stream<List<AlertModel>> watchAlerts({
    String? familyId,
    String? level,
    int limit = 50,
  }) {
    Query<Map<String, dynamic>> query = _db.collection(AppConstants.alerts);
    if (familyId != null && familyId.isNotEmpty) {
      query = query.where('familyId', isEqualTo: familyId);
    }
    if (level != null && level.isNotEmpty) {
      query = query.where('level', isEqualTo: level);
    }
    return query
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(AlertModel.fromDoc).toList());
  }

  Future<void> markAlertRead(String alertId) {
    return _db.collection(AppConstants.alerts).doc(alertId).update({
      'isRead': true,
      'readAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> resolveAlert(String alertId) {
    return _db.collection(AppConstants.alerts).doc(alertId).update({
      'status': 'resolved',
      'resolvedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<SafeZone>> watchSafeZones(String elderId) {
    return _db
        .collection(AppConstants.safeZones)
        .where('elderId', isEqualTo: elderId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(SafeZone.fromDoc).toList());
  }

  Future<void> saveSafeZone(SafeZone zone) async {
    final ref = zone.id.isEmpty
        ? _db.collection(AppConstants.safeZones).doc()
        : _db.collection(AppConstants.safeZones).doc(zone.id);
    await ref.set(zone.toMap(), SetOptions(merge: true));
  }

  Future<void> checkSafeZone({
    required AppUser elder,
    required String familyId,
    required Position position,
  }) async {
    await _db.collection(AppConstants.locations).doc(elder.id).set({
      'elderId': elder.id,
      'familyId': familyId,
      'latitude': position.latitude,
      'longitude': position.longitude,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final zones = await _db
        .collection(AppConstants.safeZones)
        .where('elderId', isEqualTo: elder.id)
        .where('active', isEqualTo: true)
        .get();
    for (final doc in zones.docs) {
      final zone = SafeZone.fromDoc(doc);
      final distance = GeoUtils.distanceMeters(
        lat1: zone.latitude,
        lng1: zone.longitude,
        lat2: position.latitude,
        lng2: position.longitude,
      );
      if (distance > zone.radiusMeters) {
        await _createAlert(
          familyId: familyId,
          elderId: elder.id,
          type: AppConstants.alertOutOfSafeZone,
          level: AppConstants.levelDanger,
          title: 'Ra khoi vung an toan',
          message:
              '${elder.fullName} dang cach ${zone.name} ${distance.toStringAsFixed(0)}m.',
          latitude: position.latitude,
          longitude: position.longitude,
        );
      }
    }
  }

  Stream<List<MedicationModel>> watchMedications(String elderId) {
    return _db
        .collection(AppConstants.medications)
        .where('elderId', isEqualTo: elderId)
        .where('active', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(MedicationModel.fromDoc).toList());
  }

  Future<void> saveMedication(MedicationModel medication) async {
    final ref = medication.id.isEmpty
        ? _db.collection(AppConstants.medications).doc()
        : _db.collection(AppConstants.medications).doc(medication.id);
    await ref.set(medication.toMap(), SetOptions(merge: true));
  }

  Future<void> confirmMedicationTaken({
    required MedicationModel medication,
    required String scheduledTime,
  }) async {
    final dateKey = DateTimeUtils.dateKey(DateTime.now());
    final logId = '${medication.id}_${dateKey}_$scheduledTime';
    final log = MedicationLog(
      id: logId,
      medicationId: medication.id,
      elderId: medication.elderId,
      familyId: medication.familyId,
      dateKey: dateKey,
      scheduledTime: scheduledTime,
      status: 'taken',
      takenAt: DateTime.now(),
    );
    await _db
        .collection(AppConstants.medicationLogs)
        .doc(logId)
        .set(log.toMap(), SetOptions(merge: true));
  }

  Future<void> checkMissedMedications({
    required AppUser elder,
    required String familyId,
  }) async {
    final now = DateTime.now();
    final dateKey = DateTimeUtils.dateKey(now);
    final meds = await _db
        .collection(AppConstants.medications)
        .where('elderId', isEqualTo: elder.id)
        .where('active', isEqualTo: true)
        .get();

    for (final doc in meds.docs) {
      final med = MedicationModel.fromDoc(doc);
      for (final time in med.times) {
        final due = _parseToday(time);
        if (due == null || now.difference(due).inMinutes < 30) continue;
        final logId = '${med.id}_${dateKey}_$time';
        final log = await _db
            .collection(AppConstants.medicationLogs)
            .doc(logId)
            .get();
        if (log.exists) continue;
        await _db.collection(AppConstants.medicationLogs).doc(logId).set({
          'medicationId': med.id,
          'elderId': elder.id,
          'familyId': familyId,
          'dateKey': dateKey,
          'scheduledTime': time,
          'status': 'missed',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        await _createAlert(
          familyId: familyId,
          elderId: elder.id,
          type: AppConstants.alertMissedMedication,
          level: AppConstants.levelWarning,
          title: 'Quen uong thuoc',
          message: '${elder.fullName} chua xac nhan ${med.name} luc $time.',
        );
      }
    }
  }

  Future<AdminStats> fetchAdminStats() async {
    final sos = await _db.collection(AppConstants.sosEvents).count().get();
    final danger = await _db
        .collection(AppConstants.alerts)
        .where(
          'level',
          whereIn: [AppConstants.levelDanger, AppConstants.levelEmergency],
        )
        .count()
        .get();
    final users = await _db.collection(AppConstants.users).count().get();
    return AdminStats(
      users: users.count ?? 0,
      sos: sos.count ?? 0,
      dangerAlerts: danger.count ?? 0,
    );
  }

  Future<void> seedDemoData(AppUser currentUser) async {
    final familyRef = _db.collection(AppConstants.families).doc('demo_family');
    final elderRef = _db.collection(AppConstants.users).doc('demo_elder');
    final caregiverIds = currentUser.role == AppConstants.roleCaregiver
        ? [currentUser.id]
        : <String>[];

    await _db.collection(AppConstants.users).doc(currentUser.id).set({
      'familyId': 'demo_family',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await elderRef.set({
      'email': 'elder.demo@antam.vn',
      'fullName': 'Ba Nguyen Thi An',
      'role': AppConstants.roleElder,
      'phone': '0900000001',
      'familyId': 'demo_family',
      'photoUrl': null,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await familyRef.set({
      'elderId': 'demo_elder',
      'caregiverIds': caregiverIds,
      'pairingCode': '123456',
      'name': 'Gia dinh An Tam Demo',
      'familyPhotoUrl': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    for (var i = 0; i < 8; i++) {
      final day = DateTime.now().subtract(Duration(days: 7 - i));
      final record = HealthRecord(
        id: '',
        elderId: 'demo_elder',
        familyId: 'demo_family',
        systolic: i == 7 ? 145 : 118 + i,
        diastolic: i == 7 ? 92 : 75 + i ~/ 2,
        heartRate: i == 5 ? 132 : 72 + i,
        spo2: i == 6 ? 91 : 97,
        bloodSugar: 5.4 + i * 0.15,
        weight: 58 + i * 0.1,
        source: i.isEven ? 'device_simulator' : 'manual',
        riskLevel: AppConstants.levelNormal,
        createdBy: currentUser.id,
        createdAt: day,
      );
      await addHealthRecord(record);
    }

    await saveMedication(
      const MedicationModel(
        id: 'demo_med_1',
        familyId: 'demo_family',
        elderId: 'demo_elder',
        name: 'Thuoc huyet ap',
        dosage: '1 vien',
        times: ['07:00', '19:00'],
        active: true,
        notes: 'Uong sau an',
        createdBy: 'demo',
      ),
    );

    await saveSafeZone(
      const SafeZone(
        id: 'demo_safe_zone',
        familyId: 'demo_family',
        elderId: 'demo_elder',
        name: 'Nha rieng',
        latitude: 10.7769,
        longitude: 106.7009,
        radiusMeters: 500,
        active: true,
      ),
    );
  }

  Future<String> _uniquePairingCode() async {
    final random = Random();
    for (var i = 0; i < 10; i++) {
      final code = (100000 + random.nextInt(900000)).toString();
      final query = await _db
          .collection(AppConstants.families)
          .where('pairingCode', isEqualTo: code)
          .limit(1)
          .get();
      if (query.docs.isEmpty) return code;
    }
    return DateTime.now().millisecondsSinceEpoch.toString().substring(7, 13);
  }

  Future<void> _createAlert({
    required String familyId,
    required String elderId,
    required String type,
    required String level,
    required String title,
    required String message,
    double? latitude,
    double? longitude,
  }) async {
    final ref = _db.collection(AppConstants.alerts).doc();
    final alert = AlertModel(
      id: ref.id,
      familyId: familyId,
      elderId: elderId,
      type: type,
      level: level,
      title: title,
      message: message,
      status: 'pending',
      isRead: false,
      latitude: latitude,
      longitude: longitude,
    );
    await ref.set(alert.toMap());
    await _notificationService.markPushQueued(ref.id);
  }

  DateTime? _parseToday(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, h, m);
  }
}

class AdminStats {
  const AdminStats({
    required this.users,
    required this.sos,
    required this.dangerAlerts,
  });

  final int users;
  final int sos;
  final int dangerAlerts;
}

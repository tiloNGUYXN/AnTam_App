import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class FirebaseProvider {
  // Khởi tạo đối tượng đại diện cho Database
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==========================================
  // 1. QUẢN LÝ TÀI KHOẢN (users) - QUAN TRỌNG CHO ĐĂNG KÝ
  // ==========================================

  // Hàm này được gọi ngay sau khi Firebase Auth cấp UID thành công
  Future<void> createUserProfile({
    required String uid,
    required String name,
    required String phone,
    required String email,
    required String role,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).set({
        'name': name,
        'phone': phone,
        'email': email,
        'role': role, // 'elder' (Cha mẹ) hoặc 'carer' (Người con)
        // Nếu là người già, tự động sinh mã thiết bị để con cái quét QR
        'device_id': role == 'elder'
            ? 'AT-${uid.substring(0, 6).toUpperCase()}'
            : null,
        'linked_elders': [], // Danh sách thiết bị Cha mẹ đang theo dõi
        'created_at': FieldValue.serverTimestamp(),
      });
      debugPrint("Đã tạo User Profile trên Database thành công!");
    } catch (e) {
      debugPrint("Lỗi tạo user: $e");
      rethrow;
    }
  }

  // Hàm ghép nối: Người con nhập ID thiết bị của Cha mẹ
  Future<void> pairWithElder(String carerUid, String elderDeviceId) async {
    try {
      final elderQuery = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'elder')
          .where('device_id', isEqualTo: elderDeviceId)
          .get();

      if (elderQuery.docs.isEmpty) {
        throw Exception("Không tìm thấy mã thiết bị này!");
      }

      await _firestore.collection('users').doc(carerUid).update({
        'linked_elders': FieldValue.arrayUnion([elderDeviceId]),
      });
    } catch (e) {
      rethrow;
    }
  }

  // ==========================================
  // 2. BẢNG CẢNH BÁO SOS (alerts)
  // ==========================================
  Future<void> sendSOSAlert(String elderName, String deviceId) async {
    try {
      await _firestore.collection('alerts').add({
        'elder_name': elderName,
        'device_id': deviceId,
        'type': 'SOS_EMERGENCY',
        'status': 'pending',
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint("Đã đẩy dữ liệu SOS lên Firebase thành công!");
    } catch (e) {
      debugPrint("Lỗi khi gửi SOS: $e");
      rethrow;
    }
  }

  Stream<QuerySnapshot> listenToActiveAlerts(String deviceId) {
    return _firestore
        .collection('alerts')
        .where('device_id', isEqualTo: deviceId)
        .where('status', isEqualTo: 'pending')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // ==========================================
  // 3. BẢNG SỨC KHỎE (health_metrics)
  // ==========================================
  Future<void> saveVitals(
    String deviceId,
    int systolic,
    int diastolic,
    int heartRate,
  ) async {
    try {
      await _firestore.collection('health_metrics').add({
        'device_id': deviceId,
        'systolic': systolic,
        'diastolic': diastolic,
        'heart_rate': heartRate,
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint("Đã lưu chỉ số sức khỏe lên Firebase!");
    } catch (e) {
      debugPrint("Lỗi khi lưu chỉ số: $e");
      rethrow;
    }
  }

  Stream<QuerySnapshot> listenToLatestVitals(String deviceId) {
    return _firestore
        .collection('health_metrics')
        .where('device_id', isEqualTo: deviceId)
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots();
  }

  // ==========================================
  // 4. QUẢN LÝ THUỐC (medications)
  // ==========================================
  Future<void> addMedication(
    String deviceId,
    String pillName,
    String timeStr,
  ) async {
    await _firestore.collection('medications').add({
      'device_id': deviceId,
      'pill_name': pillName,
      'time': timeStr,
      'is_taken': false,
    });
  }

  Stream<QuerySnapshot> getDailyMedications(String deviceId) {
    return _firestore
        .collection('medications')
        .where('device_id', isEqualTo: deviceId)
        .snapshots();
  }

  // ==========================================
  // 5. LỊCH SỬ UỐNG THUỐC (medication_history)
  // ==========================================
  Future<void> logMedicationIntake({
    required String deviceId,
    required String pillName,
    required String dose,
    required String status, // 'taken' hoặc 'missed'
    String? note,
  }) async {
    try {
      await _firestore.collection('medication_history').add({
        'device_id': deviceId,
        'pill_name': pillName,
        'dose': dose,
        'status': status,
        'note': note,
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint("Đã lưu lịch sử uống thuốc lên Firebase!");
    } catch (e) {
      debugPrint("Lỗi khi lưu lịch sử uống thuốc: $e");
      rethrow;
    }
  }

  Stream<QuerySnapshot> getMedicationHistory(String deviceId) {
    return _firestore
        .collection('medication_history')
        .where('device_id', isEqualTo: deviceId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // ==========================================
  // 6. QUẢN LÝ VÙNG AN TOÀN (safe_zones)
  // ==========================================
  Future<void> setSafeZone({
    required String deviceId,
    required double lat,
    required double lng,
    required double radius,
    required String address,
  }) async {
    try {
      await _firestore.collection('safe_zones').doc(deviceId).set({
        'device_id': deviceId,
        'latitude': lat,
        'longitude': lng,
        'radius': radius, // đơn vị mét
        'address': address,
        'updated_at': FieldValue.serverTimestamp(),
      });
      debugPrint("Đã cập nhật vùng an toàn!");
    } catch (e) {
      debugPrint("Lỗi khi đặt vùng an toàn: $e");
      rethrow;
    }
  }

  Stream<DocumentSnapshot> watchSafeZone(String deviceId) {
    return _firestore.collection('safe_zones').doc(deviceId).snapshots();
  }

  // ==========================================
  // 7. GỬI CẢNH BÁO VÙNG AN TOÀN (geofence_alerts)
  // ==========================================
  Future<void> sendGeofenceAlert({
    required String deviceId,
    required String elderName,
    required double lat,
    required double lng,
  }) async {
    try {
      await _firestore.collection('alerts').add({
        'device_id': deviceId,
        'elder_name': elderName,
        'type': 'GEOFENCE_VIOLATION',
        'status': 'pending',
        'location': '$lat, $lng',
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint("Đã gửi cảnh báo vi phạm vùng an toàn!");
    } catch (e) {
      debugPrint("Lỗi khi gửi cảnh báo Geofence: $e");
    }
  }
}

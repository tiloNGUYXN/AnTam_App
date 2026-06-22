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
  Future<void> sendSOSAlert(
    String elderName,
    String deviceId, {
    String? elderUid,
    String? sosEventId,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
  }) async {
    try {
      final data = <String, dynamic>{
        'elder_name': elderName,
        'device_id': deviceId,
        'elder_uid': elderUid,
        'sos_event_id': sosEventId,
        'type': 'SOS_EMERGENCY',
        'level': 'emergency',
        'title': 'Cảnh báo SOS',
        'message': '$elderName đang cần trợ giúp khẩn cấp.',
        'status': 'pending',
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (latitude != null && longitude != null) {
        data['latitude'] = latitude;
        data['longitude'] = longitude;
        data['location'] = '$latitude, $longitude';
      }
      if (accuracyMeters != null) {
        data['accuracy_meters'] = accuracyMeters;
      }

      await _firestore.collection('alerts').add(data);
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
        'is_confirmed': status == 'taken',
        'note': note,
        'timestamp': FieldValue.serverTimestamp(),
        'confirmed_at': status == 'taken' ? FieldValue.serverTimestamp() : null,
        'source': 'elder_confirmation',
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
    double? accuracyMeters,
    String source = 'caregiver_map',
  }) async {
    try {
      final data = <String, dynamic>{
        'device_id': deviceId,
        'elderId': deviceId,
        'name': address,
        'latitude': lat,
        'longitude': lng,
        'radius': radius, // đơn vị mét
        'radiusMeters': radius,
        'address': address,
        'active': true,
        'source': source,
        'updated_at': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (accuracyMeters != null) {
        data['accuracy_meters'] = accuracyMeters;
      }
      await _firestore.collection('safe_zones').doc(deviceId).set(data);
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
    double? distanceMeters,
    double? radiusMeters,
    double? accuracyMeters,
  }) async {
    try {
      final message =
          '$elderName đã đi ra khỏi vùng an toàn${distanceMeters == null ? '' : ' (${distanceMeters.toStringAsFixed(0)}m)'}.';
      final alertData = <String, dynamic>{
        'device_id': deviceId,
        'elder_name': elderName,
        'type': 'GEOFENCE_VIOLATION',
        'level': 'danger',
        'title': 'Vi phạm vùng an toàn',
        'message': message,
        'status': 'pending',
        'isRead': false,
        'latitude': lat,
        'longitude': lng,
        'location': '$lat, $lng',
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (distanceMeters != null) {
        alertData['distance_meters'] = distanceMeters;
      }
      if (radiusMeters != null) {
        alertData['radius_meters'] = radiusMeters;
      }
      if (accuracyMeters != null) {
        alertData['accuracy_meters'] = accuracyMeters;
      }

      await _firestore.collection('alerts').add(alertData);
      debugPrint("Đã gửi cảnh báo vi phạm vùng an toàn!");
    } catch (e) {
      debugPrint("Lỗi khi gửi cảnh báo Geofence: $e");
    }
  }
}

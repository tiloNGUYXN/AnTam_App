import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ungdung_antam/core/services/firebase_data_service.dart';

class ReminderScreen extends StatelessWidget {
  final String medicineName;
  final String dose;
  final String? note;
  final String? deviceId;
  final String? medicationId;
  final String? scheduledTime;

  const ReminderScreen({
    super.key,
    this.medicineName = "Thuốc huyết áp",
    this.dose = "1 viên",
    this.note,
    this.deviceId,
    this.medicationId,
    this.scheduledTime,
  });

  // --- Theme Colors ---
  static const Color kPrimary = Color(0xFF025082);
  static const Color kBackground = Color(0xFFF9F9FF);
  static const Color kOnSurfaceVariant = Color(0xFF44474E);
  static const Color kCheckInGreen = Color(0xFF1B6D24);
  static const Color kSurfaceContainerHighest = Color(0xFFE2E2E9);
  static const Color kSurfaceContainerLow = Color(0xFFF3F3F9);

  @override
  Widget build(BuildContext context) {
    // Xóa màu nền thanh trạng thái (status bar)
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kBackground.withValues(alpha: 0.8),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          "An Tâm",
          style: TextStyle(
            color: kPrimary,
            fontFamily: 'Manrope',
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 24),
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xFFEEEDF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: kPrimary),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Hiệu ứng Glow mờ ở góc (Background Decoration)
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                color: const Color(0xFFD1E4FF).withValues(alpha: 0.2),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD1E4FF).withValues(alpha: 0.2),
                    blurRadius: 100,
                    spreadRadius: 50,
                  ),
                ],
              ),
            ),
          ),

          // 2. Nội dung chính của màn hình
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  const SizedBox(height: 16),

                  // Tiêu đề nhắc nhở
                  const Text(
                    "Đã đến giờ!",
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontWeight: FontWeight.w800,
                      fontSize: 36,
                      color: kPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Uống $medicineName",
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontWeight: FontWeight.w600,
                      fontSize: 24,
                      color: kOnSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Biểu tượng viên thuốc phát sáng
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: kPrimary.withValues(alpha: 0.1),
                          blurRadius: 30,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.medication,
                      size: 80,
                      color: kPrimary,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Nút XÁC NHẬN khổng lồ (Sử dụng Expanded để lấp đầy không gian)
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: kCheckInGreen,
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: kCheckInGreen.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () async {
                            final resolvedDeviceId = await _resolveDeviceId();
                            if (resolvedDeviceId == null) return;

                            await _saveMedicationResponse(
                              deviceId: resolvedDeviceId,
                              status: 'taken',
                              userNote: note,
                            );

                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Đã xác nhận uống thuốc!"),
                                ),
                              );
                              Navigator.pop(context);
                            }
                          },
                          borderRadius: BorderRadius.circular(32),
                          splashColor: Colors.white.withValues(alpha: 0.2),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_circle,
                                  size: 72,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 24),
                              const Text(
                                "BẤM VÀO ĐÂY\nĐÃ UỐNG THUỐC",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 28,
                                  color: Colors.white,
                                  height: 1.3,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Nút báo thức lại (Snooze)
                  SizedBox(
                    width: double.infinity,
                    height: 70,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kSurfaceContainerHighest,
                        foregroundColor: kOnSurfaceVariant,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        final resolvedDeviceId = await _resolveDeviceId();
                        if (resolvedDeviceId == null) return;

                        await _saveMedicationResponse(
                          deviceId: resolvedDeviceId,
                          status: 'missed',
                          userNote: "Người dùng chọn nhắc lại sau",
                        );

                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                      icon: const Icon(Icons.alarm_on, size: 28),
                      label: const Text(
                        "Lát nữa nhắc lại",
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Lời dặn của bác sĩ / người thân
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: kSurfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFC4C7CF).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info, color: kPrimary, size: 28),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Lưu ý của bác sĩ",
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Color(0xFF1A1C1E),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                note ?? "Uống đúng liều lượng chỉ định.",
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  height: 1.4,
                                  color: kOnSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _resolveDeviceId() async {
    final payloadDeviceId = (deviceId ?? '').trim();
    if (payloadDeviceId.isNotEmpty) return _normalizeDeviceId(payloadDeviceId);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data() ?? {};
    final resolved = _normalizeDeviceId(
      (data['device_id'] ?? user.uid).toString(),
    );
    if ((data['device_id'] ?? '').toString().isEmpty) {
      await doc.reference.set({'device_id': resolved}, SetOptions(merge: true));
    }
    return resolved;
  }

  Future<void> _saveMedicationResponse({
    required String deviceId,
    required String status,
    String? userNote,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    await FirebaseProvider().logMedicationIntake(
      deviceId: deviceId,
      pillName: medicineName,
      dose: dose,
      status: status,
      note: userNote,
    );

    final medId = (medicationId ?? '').trim();
    if (medId.isEmpty) return;

    await FirebaseFirestore.instance.collection('medications').doc(medId).set({
      'is_taken': status == 'taken',
      'last_response_status': status,
      'last_taken_at': status == 'taken' ? FieldValue.serverTimestamp() : null,
      'last_response_at': FieldValue.serverTimestamp(),
      'last_taken_by': user?.uid,
      'last_scheduled_time': scheduledTime,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim().toUpperCase();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-$seed';
  }
}

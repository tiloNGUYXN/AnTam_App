import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import 'package:get/get.dart';

// --- IMPORT CÁC MÀN HÌNH THEO CẤU TRÚC MỚI ---
import 'package:ungdung_antam/presentation/elder/reminders/medication_schedule_view.dart';
import 'package:ungdung_antam/presentation/shared/ai/medicine_scanner/medicine_recognition_view.dart';
import 'package:ungdung_antam/presentation/shared/ai/chatbot/assistant_chatbot_view.dart';
import 'package:ungdung_antam/presentation/elder/health/personal_health_report.dart';
import 'package:ungdung_antam/presentation/elder/reminders/appointment_view_screen.dart';
import 'package:ungdung_antam/core/services/firebase_data_service.dart';

class ElderHomeScreen extends StatefulWidget {
  const ElderHomeScreen({super.key});

  @override
  State<ElderHomeScreen> createState() => _ElderHomeScreenState();
}

class _ElderHomeScreenState extends State<ElderHomeScreen> {
  Timer? _geofenceTimer;
  String? _userName;

  // --- Bảng màu cho người cao tuổi (Độ tương phản cao, dễ nhìn) ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kCard1 = Color(0xFFE8F1FF); // Xanh dương nhạt
  static const Color kCard2 = Color(0xFFE6F4EA); // Xanh lá nhạt
  static const Color kCard3 = Color(0xFFFEF7E0); // Vàng nhạt
  static const Color kCard4 = Color(0xFFF3E5F5); // Tím nhạt

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _startGeofenceCheck();
  }

  @override
  void dispose() {
    _geofenceTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists) {
        setState(() {
          _userName = doc.data()?['name'] ?? "Ông Sơn";
        });
      }
    }
  }

  void _startGeofenceCheck() {
    _geofenceTimer = Timer.periodic(const Duration(minutes: 2), (timer) {
      _checkGeofence();
    });
    _checkGeofence();
  }

  Future<void> _checkGeofence() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final deviceId = 'AT-${user.uid.substring(0, 6).toUpperCase()}';
    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final doc = await FirebaseFirestore.instance
          .collection('safe_zones')
          .doc(deviceId)
          .get();
      if (!doc.exists) return;
      final data = doc.data()!;
      final double safeLat = data['latitude'];
      final double safeLng = data['longitude'];
      final double radius = (data['radius'] as num).toDouble();
      final Distance distance = const Distance();
      final double meters = distance.as(
        LengthUnit.Meter,
        LatLng(position.latitude, position.longitude),
        LatLng(safeLat, safeLng),
      );
      if (meters > radius) {
        await FirebaseProvider().sendGeofenceAlert(
          deviceId: deviceId,
          elderName: _userName ?? "Ông Sơn",
          lat: position.latitude,
          lng: position.longitude,
        );
      }
    } catch (e) {
      debugPrint("Lỗi kiểm tra Geofence: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kBackground,
        elevation: 0,
        toolbarHeight: 90,
        title: Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Xin chào,",
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _userName ?? "Ông Sơn",
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: kPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: GestureDetector(
              onTap: () => _showLogoutConfirmDialog(context),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: kPrimary,
                  size: 32,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 16),
            // THÔNG BÁO TRẠNG THÁI
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kPrimary, Color(0xFF025082)],
                ),
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: kPrimary.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.wb_sunny_rounded,
                        color: Colors.amber,
                        size: 28,
                      ),
                      SizedBox(width: 12),
                      Text(
                        "Sáng nay",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: const Text(
                      "Chưa đến giờ uống thuốc",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Dịch vụ dành cho bác",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: kPrimary,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // LƯỚI TÍNH NĂNG CHỮ TO
            _buildFeatureCard(
              title: "Lịch Uống Thuốc",
              subtitle: "Danh sách thuốc bác cần uống",
              icon: Icons.calendar_month_rounded,
              bgColor: kCard1,
              iconColor: Colors.blue.shade800,
              onTap: () => Get.to(() => const ScheduleScreen()),
            ),
            const SizedBox(height: 20),
            _buildFeatureCard(
              title: "Lịch Khám Bệnh",
              subtitle: "Theo dõi các lần hẹn bác sĩ",
              icon: Icons.medical_services_rounded,
              bgColor: kCard4,
              iconColor: Colors.purple.shade700,
              onTap: () => Get.to(() => const ElderScheduleScreen()),
            ),
            const SizedBox(height: 20),
            _buildFeatureCard(
              title: "Quét Đơn Thuốc AI",
              subtitle: "AI tự động nhận diện và lên lịch",
              icon: Icons.document_scanner_rounded,
              bgColor: kCard2,
              iconColor: Colors.green.shade800,
              onTap: () => Get.to(() => const CameraScreen()),
            ),
            const SizedBox(height: 20),
            _buildFeatureCard(
              title: "Trợ Lý Sức Khỏe",
              subtitle: "Hỏi đáp tư vấn cùng AI An Tâm",
              icon: Icons.support_agent_rounded,
              bgColor: kCard3,
              iconColor: Colors.orange.shade800,
              onTap: () => Get.to(() => const ChatbotScreen()),
            ),
            const SizedBox(height: 20),
            _buildFeatureCard(
              title: "Báo Cáo Sức Khỏe",
              subtitle: "Xem lại các chỉ số tim mạch",
              icon: Icons.assignment_rounded,
              bgColor: Colors.white,
              iconColor: kPrimary,
              onTap: () => Get.to(() => const ElderHealthReportScreen()),
            ),
            const SizedBox(height: 140), // Khoảng trống cho BottomNav
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: iconColor.withValues(alpha: 0.1), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 44, color: iconColor),
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: kPrimary,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: iconColor.withValues(alpha: 0.5),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          title: const Row(
            children: [
              Icon(Icons.logout_rounded, color: kPrimary, size: 28),
              SizedBox(width: 12),
              Text(
                "Đăng xuất",
                style: TextStyle(
                  color: kPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
            ],
          ),
          content: const Text(
            "Ông/Bà có chắc chắn muốn thoát khỏi ứng dụng không?",
            style: TextStyle(
              fontSize: 18,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                "KHÔNG",
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFBA1A1A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);
                await FirebaseAuth.instance.signOut();
              },
              child: const Text(
                "CÓ, ĐĂNG XUẤT",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        );
      },
    );
  }
}

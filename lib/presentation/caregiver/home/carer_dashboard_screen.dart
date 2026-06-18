import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:ungdung_antam/presentation/shared/ai/chatbot/assistant_chatbot_view.dart';
import 'package:ungdung_antam/presentation/shared/ai/medicine_scanner/medicine_recognition_view.dart';
import 'package:ungdung_antam/presentation/shared/family_photo_screen.dart';
import 'package:ungdung_antam/presentation/elder/reminders/manual_add_med_screen.dart';
import 'package:ungdung_antam/presentation/caregiver/monitoring/realtime_sos_map_screen.dart';

class CarerDashboardScreen extends StatefulWidget {
  const CarerDashboardScreen({super.key});

  @override
  State<CarerDashboardScreen> createState() => _CarerDashboardScreenState();
}

class _CarerDashboardScreenState extends State<CarerDashboardScreen> {
  // --- Bảng màu chuẩn ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kSurfaceLowest = Color(0xFFFFFFFF);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kError = Color(0xFFBA1A1A);

  String? _elderDeviceId;

  @override
  void initState() {
    super.initState();
    _listenForAlerts();
  }

  // --- HÀM LẮNG NGHE TẤT CẢ CẢNH BÁO TỪ FIRESTORE ---
  void _listenForAlerts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final linkedElders = userDoc.data()?['linked_elders'] as List?;

    if (linkedElders == null || linkedElders.isEmpty) return;
    final String elderDeviceId = _normalizeDeviceId(linkedElders[0].toString());
    if (mounted) {
      setState(() => _elderDeviceId = elderDeviceId);
    }

    FirebaseFirestore.instance
        .collection('alerts')
        .where('device_id', isEqualTo: elderDeviceId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((snapshot) {
          for (var change in snapshot.docChanges) {
            if (change.type == DocumentChangeType.added) {
              final data = change.doc.data() as Map<String, dynamic>;
              _handleIncomingAlert(change.doc.id, data);
            }
          }
        });
  }

  void _handleIncomingAlert(String alertId, Map<String, dynamic> data) {
    String type = data['type'] ?? '';
    String elderName = data['elder_name'] ?? 'Người thân';

    if (type == 'SOS_EMERGENCY' || type == 'GEOFENCE_VIOLATION') {
      // 1. Xử lý tọa độ an toàn để tránh lỗi "Bad state: No element"
      double lat = 0.0;
      double lng = 0.0;
      try {
        final rawLat = data['latitude'];
        final rawLng = data['longitude'];
        if (rawLat is num && rawLng is num) {
          lat = rawLat.toDouble();
          lng = rawLng.toDouble();
        } else {
          String locationStr = data['location'] ?? '0,0';
          List<String> coords = locationStr.split(',');
          if (coords.length >= 2) {
            lat = double.parse(coords[0].trim());
            lng = double.parse(coords[1].trim());
          }
        }
      } catch (e) {
        debugPrint("Lỗi phân tích tọa độ: $e");
      }

      String title = type == 'SOS_EMERGENCY'
          ? "CẢNH BÁO SOS!"
          : "VI PHẠM VÙNG AN TOÀN!";
      String message = type == 'SOS_EMERGENCY'
          ? "$elderName đang cần trợ giúp khẩn cấp!"
          : "$elderName đã đi ra khỏi vùng an toàn!";

      if (!mounted) return;

      // 2. Sử dụng Get.dialog với addPostFrameCallback để tránh lỗi !_debugLocked
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Nếu đã có dialog rồi thì không hiện thêm cái nữa
        if (Get.isDialogOpen == true) return;

        Get.dialog(
          AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: kError,
                  size: 30,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    color: kError,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Text(
              message,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  // Cập nhật trạng thái và đóng dialog qua GetX
                  FirebaseFirestore.instance
                      .collection('alerts')
                      .doc(alertId)
                      .update({'status': 'viewed'});
                  Get.back();
                },
                child: const Text(
                  "Đã hiểu",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  FirebaseFirestore.instance
                      .collection('alerts')
                      .doc(alertId)
                      .update({'status': 'viewed'});
                  Get.back(); // Đóng dialog
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    final deviceId = (data['device_id'] ?? '').toString();
                    Get.to(
                      () => SOSMapScreen(
                        latitude: lat,
                        longitude: lng,
                        elderDeviceId: deviceId.isEmpty
                            ? null
                            : _normalizeDeviceId(deviceId),
                        elderName: elderName,
                      ),
                    );
                  });
                },
                child: const Text(
                  "Xem bản đồ",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          barrierDismissible: false,
        );
      });
    }
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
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
      appBar: _buildAppBar(),
      body: _buildDashboardContent(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFFF7F9FB).withValues(alpha: 0.8),
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: kPrimaryContainer, width: 2),
            ),
            child: const CircleAvatar(
              backgroundImage: NetworkImage(
                'https://lh3.googleusercontent.com/aida-public/AB6AXuBqjQki-TXD0WSfa5l0mh5oLKzJokONmj3UX5j0G5TWwLesMdDhuA8cpvaFaV_p7vYBdYZ4d3-o_iIp4F-1U_DMJQeMYS-pcJCmyIYLdCFZxMPms3vMvv114G2TCu91PCreR3cQ5-nE7J4LuvyCwvNw61h7gSTbQ1VjE4CHSgCp8kCV4n_bDyPqajv3sBvTXcGQdmGdhUS1mqk1yeQGMY_Zal9l3ZNJc8j0seY-ep8jkfuL2ivXJxrj_pv77D7Je-y5Ylz2YRpPiAk',
              ),
              backgroundColor: Colors.transparent,
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            "An Tâm Con",
            style: TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: kPrimary,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_rounded, color: kPrimary),
          onPressed: () {},
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildDashboardContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 120),
      child: Column(
        children: [
          _buildHeroCard(),
          const SizedBox(height: 32),
          _buildBentoGrid(),
          const SizedBox(height: 24),
          _buildHeartHealthInsight(),
          const SizedBox(height: 16),
          _buildInfoNote(),
        ],
      ),
    );
  }

  Widget _buildInfoNote() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFDBD0).withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFFB59E).withValues(alpha: 0.2),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: Color(0xFF842500)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              "Chỉ số của bà đang ở mức ổn định tuyệt vời.",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF842500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.1,
      children: [
        _buildBentoCard(
          title: "Quét thuốc",
          subtitle: "AI nhận diện đơn",
          icon: Icons.document_scanner_rounded,
          bgColor: kSurfaceLowest,
          iconBg: const Color(0xFFCFE4FF),
          iconColor: kPrimary,
          textColor: kOnSurface,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CameraScreen()),
          ),
        ),
        _buildBentoCard(
          title: "AI Chatbot",
          subtitle: "Hỏi đáp sức khỏe",
          icon: Icons.smart_toy_rounded,
          bgColor: kSurfaceLowest,
          iconBg: const Color(0xFFD8E6DC),
          iconColor: kSecondary,
          textColor: kOnSurface,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChatbotScreen()),
          ),
        ),
        _buildBentoCard(
          title: "Thêm lịch",
          subtitle: "Cài đặt nhắc nhở",
          icon: Icons.add_circle_outline_rounded,
          bgColor: kSurfaceLowest,
          iconBg: const Color(0xFFE6E8EA),
          iconColor: kOnSurfaceVariant,
          textColor: kOnSurface,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddMedicineScreen()),
          ),
        ),
        _buildBentoCard(
          title: "Kho ảnh",
          subtitle: "Kỷ niệm gia đình",
          icon: Icons.photo_library_rounded,
          bgColor: kSurfaceLowest,
          iconBg: const Color(0xFFFBE5C8),
          iconColor: const Color(0xFFD97706),
          textColor: kOnSurface,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FamilyPhotosScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00385E), Color(0xFF025082)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.3),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _medicationHistoryStream(),
        builder: (context, snapshot) {
          final stats = _calculateTodayResponseStats(snapshot.data?.docs ?? []);
          final isLoading =
              _elderDeviceId == null ||
              snapshot.connectionState == ConnectionState.waiting;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Tổng quan Hôm nay",
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    isLoading ? "--%" : "${stats.percent}%",
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    "Phản hồi",
                    style: TextStyle(fontSize: 18, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                height: 12,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: isLoading ? 0 : stats.ratio,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (snapshot.hasError)
                const Text(
                  "Không tải được dữ liệu phản hồi hôm nay",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildHeroLegendItem(
                      color: const Color(0xFFD8E6DC),
                      text: isLoading ? "Đang tải" : "${stats.taken} Đã uống",
                    ),
                    _buildHeroLegendItem(
                      color: const Color(0xFFFFB59E),
                      text: isLoading ? "..." : "${stats.notTaken} Chưa uống",
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _medicationHistoryStream() {
    final deviceId = _elderDeviceId;
    if (deviceId == null) return null;

    return FirebaseFirestore.instance
        .collection('medication_history')
        .where('device_id', isEqualTo: deviceId)
        .orderBy('timestamp', descending: true)
        .limit(80)
        .snapshots();
  }

  _ResponseStats _calculateTodayResponseStats(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    var taken = 0;
    var notTaken = 0;
    final now = DateTime.now();

    for (final doc in docs) {
      final data = doc.data();
      final createdAt = _readDate(data['timestamp']);
      if (createdAt == null || !_isSameDay(createdAt, now)) continue;

      final status = (data['status'] ?? '').toString().toLowerCase();
      if (status == 'taken') {
        taken++;
      } else {
        notTaken++;
      }
    }

    final total = taken + notTaken;
    final ratio = total == 0 ? 0.0 : taken / total;
    return _ResponseStats(
      taken: taken,
      notTaken: notTaken,
      ratio: ratio.clamp(0.0, 1.0),
    );
  }

  Widget _buildHeroLegendItem({required Color color, required String text}) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  Widget _buildBentoCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color bgColor,
    required Color iconBg,
    required Color iconColor,
    required Color textColor,
    Color? subTextColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 25,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: subTextColor ?? kOnSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeartHealthInsight() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F6),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Sức khỏe trái tim",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD8E6DC),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  "Ổn định",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF3D4A43),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Huyết áp sáng nay",
                    style: TextStyle(fontSize: 14, color: kOnSurfaceVariant),
                  ),
                  SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        "120/80",
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: kOnSurface,
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        "mmHg",
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _miniBar(0.6),
                  _miniBar(0.4),
                  _miniBar(0.8),
                  _miniBar(0.5),
                  _miniBar(0.7),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniBar(double heightFactor) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      width: 12,
      height: 48 * heightFactor,
      decoration: BoxDecoration(
        color: kSecondary,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _ResponseStats {
  const _ResponseStats({
    required this.taken,
    required this.notTaken,
    required this.ratio,
  });

  final int taken;
  final int notTaken;
  final double ratio;

  int get percent => (ratio * 100).round();
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Đảm bảo đường dẫn này trỏ đúng đến file firebase_provider.dart của bạn
import 'package:ungdung_antam/core/services/firebase_data_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // 1. KHỞI TẠO FIREBASE & MÃ THIẾT BỊ LẮNG NGHE
  final FirebaseProvider _db = FirebaseProvider();
  final String targetDeviceId = "AT-TEST01"; // Dummy ID để test Real-time

  // --- Theme Colors ---
  static const Color kPrimary = Color(0xFF025082);
  static const Color kSecondary = Color(0xFF2E7D32);
  static const Color kTertiary = Color(0xFFC62828);
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kSurface = Color(0xFFFFFFFF);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF40484C);
  static const Color kOutline = Color(0xFF70787D);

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
      // 1. TOP APP BAR
      appBar: AppBar(
        backgroundColor: kBackground.withValues(alpha: 0.95),
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 70,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFE2E8F0),
                image: DecorationImage(
                  image: NetworkImage(
                    'https://api.dicebear.com/7.x/avataaars/png?seed=Nam',
                  ), // Thay ảnh avatar an toàn
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              "An Tâm",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w800,
                fontSize: 24,
                color: Color(0xFF00385E),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: Color(0xFF00385E),
              size: 28,
            ),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),

      // 2. MAIN BODY
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: 120,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            const Text(
              "Chào Nam, Bố mẹ thế nào rồi?",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w800,
                fontSize: 24,
                color: kPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "Cập nhật lúc 10:30, Hôm nay",
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: kOnSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),

            // Parents Summary Card (Giữ nguyên UI của bạn)
            Row(
              children: [
                Expanded(
                  child: _buildParentCard(
                    name: "Bố Hùng",
                    status: "Ổn định",
                    statusColor: kSecondary,
                    borderColor: Colors.green.shade100,
                    imageUrl:
                        'https://api.dicebear.com/7.x/avataaars/png?seed=Bo',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildParentCard(
                    name: "Mẹ Lan",
                    status: "Cần chú ý",
                    statusColor: kTertiary,
                    borderColor: Colors.orange.shade100,
                    imageUrl:
                        'https://api.dicebear.com/7.x/avataaars/png?seed=Me',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // THẺ CẢNH BÁO REAL-TIME FIREBASE
            _buildRealtimeAlertCard(),
            const SizedBox(height: 32),

            // THẺ CHỈ SỐ SỨC KHỎE REAL-TIME FIREBASE
            const Text(
              "Chỉ số mới nhất",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xFF00385E),
              ),
            ),
            const SizedBox(height: 16),
            _buildVitalsGrid(),
            const SizedBox(height: 32),

            // Medication Status (Giữ nguyên UI của bạn)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Trạng thái thuốc",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Color(0xFF00385E),
                  ),
                ),
                Text(
                  "Xem tất cả",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: kPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildMedicineItem(
              name: "Thuốc Huyết áp Sáng",
              time: "8:00",
              statusText: "Đã uống lúc 8:05",
              isTaken: true,
            ),
            const SizedBox(height: 12),
            _buildMedicineItem(
              name: "Thuốc Tiểu đường Tối",
              time: "18:00",
              statusText: "Chưa uống",
              isTaken: false,
            ),
            const SizedBox(height: 32),

            // Compliance Stats Chart (Giữ nguyên UI của bạn)
            const Text(
              "Tuân thủ tuần qua",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xFF00385E),
              ),
            ),
            const SizedBox(height: 16),
            _buildChartCard(),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET FIREBASE 1: THẺ CẢNH BÁO (LẮNG NGHE SOS)
  // ==========================================
  Widget _buildRealtimeAlertCard() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.listenToActiveAlerts(targetDeviceId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: kPrimary),
          );
        }

        // Kiểm tra xem có cảnh báo nào đang ở trạng thái 'pending' không
        bool hasAlert = snapshot.hasData && snapshot.data!.docs.isNotEmpty;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: hasAlert ? Colors.red.shade50 : Colors.green.shade50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: hasAlert ? Colors.red.shade100 : Colors.green.shade100,
              width: 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: hasAlert ? kTertiary : kSecondary,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: hasAlert
                          ? Colors.red.shade200
                          : Colors.green.shade200,
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  hasAlert ? Icons.priority_high_rounded : Icons.shield_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasAlert ? "Cảnh báo khẩn cấp (SOS)" : "Hệ thống An toàn",
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: hasAlert
                            ? Colors.red.shade900
                            : Colors.green.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasAlert
                          ? "Phát hiện tín hiệu cầu cứu từ thiết bị của Bố/Mẹ. Hãy kiểm tra ngay!"
                          : "Không có cảnh báo bất thường nào trong ngày hôm nay.",
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: hasAlert
                            ? Colors.red.shade900.withValues(alpha: 0.9)
                            : Colors.green.shade900.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // WIDGET FIREBASE 2: CHỈ SỐ SỨC KHỎE
  // ==========================================
  Widget _buildVitalsGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.listenToLatestVitals(targetDeviceId),
      builder: (context, snapshot) {
        int systolic = 0;
        int diastolic = 0;
        int heartRate = 0;
        String time = "--:--";

        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          final data = snapshot.data!.docs.first.data() as Map<String, dynamic>;
          systolic = data['systolic'] ?? 0;
          diastolic = data['diastolic'] ?? 0;
          heartRate = data['heart_rate'] ?? 0;

          if (data['timestamp'] != null) {
            final DateTime dt = (data['timestamp'] as Timestamp).toDate();
            time =
                "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
          }
        }

        return Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kSurface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D00385E),
                      blurRadius: 20,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.water_drop_rounded,
                            color: Colors.blue.shade600,
                            size: 20,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          time,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: Colors.grey.shade500,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "$systolic/$diastolic",
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: kPrimary,
                        letterSpacing: -1,
                      ),
                    ),
                    const Text(
                      "mmHg",
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: kOutline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kSurface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D00385E),
                      blurRadius: 20,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.favorite_rounded,
                            color: kTertiary,
                            size: 20,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          time,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: Colors.grey.shade500,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "$heartRate",
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: kPrimary,
                      ),
                    ),
                    const Text(
                      "BPM",
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: kOutline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // --- CÁC WIDGET GIAO DIỆN TĨNH ---

  Widget _buildParentCard({
    required String name,
    required String status,
    required Color statusColor,
    required Color borderColor,
    required String imageUrl,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D00385E),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 4),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(50),
              child: Image.network(imageUrl, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: kOnSurface,
            ),
          ),
          Text(
            status,
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicineItem({
    required String name,
    required String time,
    required String statusText,
    required bool isTaken,
  }) {
    Color bgColor = isTaken ? Colors.green.shade50 : Colors.red.shade50;
    Color iconColor = isTaken ? kSecondary : kTertiary;
    IconData icon = isTaken
        ? Icons.check_circle_rounded
        : Icons.schedule_rounded;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isTaken
              ? Colors.grey.withValues(alpha: 0.1)
              : Colors.red.shade50,
          width: isTaken ? 1 : 2,
        ),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 10)],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: kOnSurface,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        time,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          color: iconColor,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: isTaken ? FontWeight.w500 : FontWeight.bold,
                    fontSize: 14,
                    color: iconColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kPrimary,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "92%",
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontWeight: FontWeight.w800,
                      fontSize: 36,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    "Mức độ tuân thủ",
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.trending_up_rounded,
                        color: Colors.greenAccent,
                        size: 16,
                      ),
                      SizedBox(width: 4),
                      Text(
                        "+5%",
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.greenAccent,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    "so với tuần trước",
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 64,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildChartBar(0.5, false),
                _buildChartBar(0.75, false),
                _buildChartBar(0.66, false),
                _buildChartBar(0.83, false),
                _buildChartBar(1.0, false),
                _buildChartBar(0.75, true),
                _buildChartBar(0.5, false),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ["Th2", "Th3", "Th4", "Th5", "Th6", "Th7", "CN"]
                .map(
                  (day) => Text(
                    day,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildChartBar(double heightFactor, bool isToday) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FractionallySizedBox(
          heightFactor: heightFactor,
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              color: isToday
                  ? Colors.white.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.2),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
              border: isToday
                  ? const Border(top: BorderSide(color: Colors.white, width: 2))
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

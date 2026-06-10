import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FeedbackReportScreen extends StatelessWidget {
  const FeedbackReportScreen({super.key});

  // --- BẢNG MÀU CHUẨN TỪ HTML TAILWIND ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kSurfaceContainerHigh = Color(0xFFE6E8EA);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);

  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);

  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryContainer = Color(0xFF8E2900);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kOnTertiaryFixed = Color(0xFF390B00);

  static const Color kError = Color(0xFFBA1A1A);
  static const Color kErrorContainer = Color(0xFFFFDAD6);
  static const Color kOnErrorContainer = Color(0xFF93000A);
  static const Color kOutline = Color(0xFF727780);
  static const Color kOutlineVariant = Color(0xFFC1C7D0);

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
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 8,
          bottom: 120,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildOverviewCards(),
            const SizedBox(height: 24),
            _buildInsightAlert(),
            const SizedBox(height: 32),
            _buildHistorySection(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: kBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 24,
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
              backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=47'),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            "An Tâm Analytics",
            style: TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: kPrimary,
            ),
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          child: IconButton(
            icon: const Icon(Icons.notifications_rounded, color: kPrimary),
            style: IconButton.styleFrom(backgroundColor: kSurfaceContainerLow),
            onPressed: () {},
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Báo cáo Phản hồi",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: kPrimary,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: 8),
        Text(
          "Mức độ tuân thủ và thời gian phản hồi nhắc nhở dùng thuốc.",
          style: TextStyle(fontSize: 16, color: kOnSurfaceVariant),
        ),
      ],
    );
  }

  // --- PHẦN TỔNG QUAN (VÒNG TRÒN & BIỂU ĐỒ) ---
  Widget _buildOverviewCards() {
    return Column(
      children: [
        // Card Tỷ lệ phản hồi
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: kSurfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              const Text(
                "Tỷ lệ phản hồi",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: kOnSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: 0.85,
                      strokeWidth: 12,
                      backgroundColor: kSurfaceContainerHigh,
                      color: kSecondary,
                      strokeCap: StrokeCap.round,
                    ),
                    const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "85%",
                          style: TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.w900,
                            color: kPrimary,
                            height: 1.0,
                            letterSpacing: -2,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Khá tốt",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: kSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Card Tần suất theo buổi
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: kSurfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Tần suất theo buổi",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: kPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Phân bổ phản hồi trong ngày",
                        style: TextStyle(
                          fontSize: 14,
                          color: kOnSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Icon(
                    Icons.bar_chart_rounded,
                    color: kOutlineVariant,
                    size: 32,
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SizedBox(
                height: 160,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildBarChartItem("Sáng", "95%", 0.95, kSecondary),
                    const SizedBox(width: 16),
                    _buildBarChartItem("Trưa", "45%", 0.45, kTertiaryContainer),
                    const SizedBox(width: 16),
                    _buildBarChartItem("Tối", "80%", 0.80, kSecondary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Cột biểu đồ
  Widget _buildBarChartItem(
    String label,
    String percentText,
    double heightFactor,
    Color color,
  ) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: heightFactor,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: kOnSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            percentText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: heightFactor < 0.5 ? kTertiary : kOutline,
            ),
          ),
        ],
      ),
    );
  }

  // --- LỜI KHUYÊN (INSIGHT ALERT) ---
  Widget _buildInsightAlert() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: kTertiaryFixed,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.warning_rounded, color: kOnTertiaryFixed),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Thường quên thuốc buổi trưa",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: kPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Dữ liệu cho thấy phản hồi vào buổi trưa thường xuyên bị trễ hoặc bỏ qua. Đề xuất điều chỉnh thời gian nhắc nhở hoặc gọi điện hỗ trợ trực tiếp.",
                  style: TextStyle(
                    fontSize: 14,
                    color: kOnSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryContainer,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.schedule_rounded, size: 18),
                  label: const Text(
                    "Điều chỉnh lịch",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- LỊCH SỬ GẦN ĐÂY ---
  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Lịch sử gần đây",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: kPrimary,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: kSurfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              _buildHistoryItem(
                title: "Thuốc Huyết Áp (Sáng)",
                time: "Hôm nay, 08:00 AM",
                status: "Đúng giờ",
                note: "Phản hồi sau 5p",
                icon: Icons.check_circle_rounded,
                iconBg: kSecondaryContainer,
                iconColor: kOnSecondaryContainer,
                statusColor: kSecondary,
              ),
              _buildHistoryItem(
                title: "Thuốc Tiểu Đường (Trưa)",
                time: "Hôm qua, 12:00 PM",
                status: "Bỏ qua",
                note: "Không phản hồi",
                icon: Icons.cancel_rounded,
                iconBg: kErrorContainer,
                iconColor: kOnErrorContainer,
                statusColor: kError,
              ),
              _buildHistoryItem(
                title: "Vitamin (Tối)",
                time: "Hôm qua, 19:00 PM",
                status: "Đúng giờ",
                note: "Phản hồi sau 2p",
                icon: Icons.check_circle_rounded,
                iconBg: kSecondaryContainer,
                iconColor: kOnSecondaryContainer,
                statusColor: kSecondary,
              ),
              _buildHistoryItem(
                title: "Thuốc Khớp (Tối)",
                time: "2 ngày trước, 20:00 PM",
                status: "Trễ",
                note: "Phản hồi sau 45p",
                icon: Icons.schedule_rounded,
                iconBg: kTertiaryFixed,
                iconColor: kOnTertiaryFixed,
                statusColor: kTertiary,
                isLast: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryItem({
    required String title,
    required String time,
    required String status,
    required String note,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required Color statusColor,
    bool isLast = false,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: kPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 12,
                      color: kOnSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                status,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(note, style: const TextStyle(fontSize: 12, color: kOutline)),
            ],
          ),
        ],
      ),
    );
  }
}

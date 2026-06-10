import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  // --- BẢNG MÀU CHUẨN TỪ TAILWIND ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryContainer = Color(0xFF8E2900);
  static const Color kTertiaryFixedDim = Color(0xFFFFB59E);
  static const Color kOnTertiaryFixedVariant = Color(0xFF842500);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kSurfaceContainer = Color(0xFFECEEF0);
  static const Color kSurfaceContainerHighest = Color(0xFFE0E3E5);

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
      appBar: _buildAppBar(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: 120,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildUrgentSOSCard(),
            const SizedBox(height: 32),
            _buildTodaySection(),
            const SizedBox(height: 32),
            _buildYesterdaySection(),
            const SizedBox(height: 32),
            _buildInsightsGrid(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: kBackground.withValues(alpha: 0.95),
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false, // Tắt nút quay lại vì đây là Tab chính
      title: const Text(
        "Thông báo",
        style: TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.bold,
          fontSize: 24,
          color: kPrimary,
          letterSpacing: -0.5,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.filter_list_rounded,
            color: kPrimary,
            size: 28,
          ),
          onPressed: () {},
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  // --- THẺ CẢNH BÁO KHẨN CẤP ---
  Widget _buildUrgentSOSCard() {
    return Container(
      decoration: BoxDecoration(
        color: kTertiaryContainer,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: kTertiary.withValues(alpha: 0.1),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(2),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: kTertiary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.emergency_share_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Text(
                          "CẢNH BÁO KHẨN CẤP",
                          style: TextStyle(
                            color: kTertiary,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kTertiary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          "Ngay bây giờ",
                          style: TextStyle(
                            color: kTertiaryContainer,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Ông Sơn vừa nhấn nút SOS.",
                    style: TextStyle(
                      color: kOnSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Vị trí được xác định tại Phòng Khách. Hệ thống đang kết nối cuộc gọi khẩn cấp.",
                    style: TextStyle(
                      color: kOnSurfaceVariant,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [kTertiary, kTertiaryContainer],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () {},
                            child: const Text(
                              "Gọi ngay",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kSurfaceContainer,
                              foregroundColor: kTertiary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () {},
                            child: const Text(
                              "Xem vị trí",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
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
    );
  }

  Widget _buildTodaySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Hôm nay",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: kOnSurface,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text(
                "Đánh dấu đã đọc",
                style: TextStyle(
                  color: kPrimary,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildNotificationCard(
          title: "Quên uống thuốc",
          time: "10:30",
          desc: "Liều thuốc huyết áp lúc 10:00 sáng chưa được xác nhận.",
          icon: Icons.medication_rounded,
          iconBgColor: kTertiaryFixedDim,
          iconColor: kOnTertiaryFixedVariant,
        ),
        const SizedBox(height: 12),
        _buildNotificationCard(
          title: "Báo cáo sức khỏe tuần",
          time: "08:15",
          desc: "Báo cáo tổng hợp từ ngày 01/10 - 07/10 đã sẵn sàng để xem.",
          icon: Icons.assignment_rounded,
          iconBgColor: const Color(0xFFCFE4FF),
          iconColor: kPrimary,
        ),
      ],
    );
  }

  Widget _buildYesterdaySection() {
    return Opacity(
      opacity: 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Hôm qua",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: kOnSurface,
            ),
          ),
          const SizedBox(height: 12),
          _buildNotificationCard(
            title: "Hoạt động bất thường",
            time: "23:45",
            desc: "Phát hiện di chuyển tại khu vực bếp vào đêm khuya.",
            icon: Icons.directions_walk_rounded,
            iconBgColor: kSurfaceContainerHighest,
            iconColor: kOnSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard({
    required String title,
    required String time,
    required String desc,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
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
              color: iconBgColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor),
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
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: kOnSurface,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: kOnSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    color: kOnSurfaceVariant,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsGrid() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 180,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kPrimary, kPrimaryContainer],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(32),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -20,
                right: -20,
                child: Icon(
                  Icons.analytics_rounded,
                  size: 120,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    "Xu hướng sức khỏe",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 200,
                    child: Text(
                      "Chỉ số nhịp tim tuần này ổn định hơn 15% so với tuần trước.",
                      style: TextStyle(
                        color: Colors.blue.shade100,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

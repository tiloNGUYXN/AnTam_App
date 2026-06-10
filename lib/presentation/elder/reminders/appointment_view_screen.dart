import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ElderScheduleScreen extends StatefulWidget {
  const ElderScheduleScreen({super.key});

  @override
  State<ElderScheduleScreen> createState() => _ElderScheduleScreenState();
}

class _ElderScheduleScreenState extends State<ElderScheduleScreen> {
  // --- BẢNG MÀU CHUẨN TỪ HTML TAILWIND ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kPrimaryFixed = Color(0xFFCFE4FF);
  static const Color kOnPrimary = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kOnTertiaryFixedVariant = Color(0xFF842500);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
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
          left: 16,
          right: 16,
          top: 24,
          bottom: 120,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildUrgentReminderCard(),
            const SizedBox(height: 32),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                "Lịch uống thuốc hôm nay",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildScheduleList(),
          ],
        ),
      ),
      extendBody: true, // Để nội dung chìm dưới thanh BottomNav trong suốt
      bottomNavigationBar: _buildGlassBottomNav(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: kSurfaceContainerLow,
      elevation: 0,
      toolbarHeight: 80,
      titleSpacing: 24,
      title: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                ),
              ],
            ),
            child: const CircleAvatar(
              backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=5'),
            ),
          ),
          const SizedBox(width: 16),
          const Text(
            "An Tâm Cha Mẹ",
            style: TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.w900,
              fontSize: 22,
              color: kPrimary,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 24),
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.settings_rounded, color: kPrimary, size: 32),
            onPressed: () {},
          ),
        ),
      ],
    );
  }

  // --- THẺ NHẮC NHỞ KHẨN CẤP SIÊU TO ---
  Widget _buildUrgentReminderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.06),
            blurRadius: 30,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Hiệu ứng trang trí mờ ở góc phải
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: kSecondaryContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            top: -40,
            right: -40,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                width: 160,
                height: 160,
                color: Colors.transparent,
              ),
            ),
          ),

          // Nội dung chính
          Column(
            children: [
              // Tag Trạng thái
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: kTertiaryFixed,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.alarm_rounded,
                      color: kOnTertiaryFixedVariant,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      "ĐẾN GIỜ UỐNG THUỐC",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: kOnTertiaryFixedVariant,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Giờ siêu to
              const Text(
                "08:00",
                style: TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w900,
                  color: kPrimary,
                  height: 1.0,
                  letterSpacing: -2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Sáng nay",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: kOnSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              // Khối thông tin thuốc
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: kSurfaceContainerLowest,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: kPrimaryFixed,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.medication_rounded,
                        color: kPrimary,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Thuốc Huyết áp",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: kPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "1 viên - Sau khi ăn sáng",
                      style: TextStyle(fontSize: 18, color: kOnSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Nút xác nhận khổng lồ
              Container(
                width: double.infinity,
                height: 80,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kPrimary, kPrimaryContainer],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: kPrimary.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  icon: const Icon(
                    Icons.check_circle_rounded,
                    color: kOnPrimary,
                    size: 36,
                  ),
                  label: const Text(
                    "XÁC NHẬN ĐÃ UỐNG",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: kOnPrimary,
                    ),
                  ),
                  onPressed: () {
                    // TODO: Xử lý cập nhật trạng thái lên Firebase
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- DANH SÁCH LỊCH TRÌNH TIẾP THEO ---
  Widget _buildScheduleList() {
    return Column(
      children: [
        _buildScheduleItem(
          time: "12:00",
          title: "Thuốc Bổ não",
          desc: "1 viên - Sau ăn trưa",
          showTimeline: true,
        ),
        const SizedBox(height: 16),
        _buildScheduleItem(
          time: "18:00",
          title: "Thuốc Tiểu đường",
          desc: "1 viên - Trước ăn tối 30p",
          showTimeline: false,
        ),
      ],
    );
  }

  Widget _buildScheduleItem({
    required String time,
    required String title,
    required String desc,
    required bool showTimeline,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Đường kẻ dọc (Timeline)
          if (showTimeline)
            Positioned(
              left: 28,
              top: 60,
              bottom: -36,
              child: Container(
                width: 2,
                color: kOutlineVariant.withValues(alpha: 0.3),
              ),
            ),

          Row(
            children: [
              // Vòng tròn giờ
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: kSurfaceContainerLowest,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: kOutlineVariant.withValues(alpha: 0.2),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    time,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: kOnSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),

              // Thông tin
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: kPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      desc,
                      style: const TextStyle(
                        fontSize: 16,
                        color: kOnSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              // Icon lịch
              const Icon(
                Icons.schedule_rounded,
                color: kOutlineVariant,
                size: 32,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- THANH ĐIỀU HƯỚNG ĐÁY (GLASSMORPHISM) ---
  Widget _buildGlassBottomNav() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 100,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 40,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.home_rounded,
                label: "Trang chủ",
                isSelected: false,
              ),
              _buildNavItem(
                icon: Icons.medication_rounded,
                label: "Lịch thuốc",
                isSelected: true,
              ), // Đang chọn
              _buildNavItem(
                icon: Icons.notifications_rounded,
                label: "Nhắc nhở",
                isSelected: false,
              ),
              _buildNavItem(
                icon: Icons.emergency_rounded,
                label: "Hỗ trợ",
                isSelected: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? kPrimaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : const Color(0xFF54615A),
              size: 28,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF54615A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CallHistoryScreen extends StatelessWidget {
  const CallHistoryScreen({super.key});

  // --- BẢNG MÀU CHUẨN TỪ TAILWIND ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryContainer = Color(0xFF8E2900);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kOutline = Color(0xFF727780);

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
            _buildHeader(),
            const SizedBox(height: 24),
            _buildEmergencyMissedCall(),
            const SizedBox(height: 16),
            _buildNormalCallCard(
              name: "Ông Sơn",
              time: "12:45",
              duration: "05:12",
              icon: Icons.call_made_rounded,
              iconColor: kSecondary,
              type: "Cuộc gọi đi",
            ),
            const SizedBox(height: 16),
            _buildMissedCallCard(name: "Bà Sửu", time: "10:15"),
            const SizedBox(height: 16),
            _buildNormalCallCard(
              name: "Bà Sửu",
              time: "08:30",
              duration: "12:30",
              icon: Icons.call_received_rounded,
              iconColor: kSecondary,
              type: "Cuộc gọi đến",
            ),
            const SizedBox(height: 16),
            _buildNormalCallCard(
              name: "BS. Tuấn (Nội khoa)",
              time: "Hôm qua",
              duration: "02:15",
              icon: Icons.call_made_rounded,
              iconColor: kSecondary,
              type: "Cuộc gọi đi",
              isAvatarText: true,
            ),
            const SizedBox(height: 40),
            _buildMessagingStats(),
          ],
        ),
      ),
      extendBody: true,
      bottomNavigationBar: _buildGlassBottomNav(),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: kBackground.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: kPrimary, size: 28),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        "Liên lạc",
        style: TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.bold,
          fontSize: 24,
          color: kPrimary,
          letterSpacing: -0.5,
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.blue.shade200, width: 2),
          ),
          child: const CircleAvatar(
            backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=47'),
            backgroundColor: Colors.transparent,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Thống kê hôm nay",
              style: TextStyle(
                color: kSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 4),
            Text(
              "Lịch sử Cuộc gọi",
              style: TextStyle(
                color: kOnSurface,
                fontWeight: FontWeight.w900,
                fontSize: 28,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: kTertiaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            "3 BỎ LỠ",
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmergencyMissedCall() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: kTertiary.withValues(alpha: 0.1), width: 2),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: kTertiary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                "KHẨN CẤP",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          Column(
            children: [
              Row(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black12, blurRadius: 10),
                          ],
                          image: const DecorationImage(
                            image: NetworkImage(
                              'https://i.pravatar.cc/150?img=11',
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: kTertiary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: kSurfaceContainerLow,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.call_missed_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Ông Sơn",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: kOnSurface,
                        ),
                      ),
                      Text(
                        "Cuộc gọi nhỡ lúc 14:20",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: kTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [kTertiary, kTertiaryContainer],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(
                          Icons.call_rounded,
                          color: Colors.white,
                        ),
                        label: const Text(
                          "Gọi lại ngay",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        onPressed: () {},
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: kSecondary,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {},
                      child: const Icon(Icons.chat_bubble_rounded),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNormalCallCard({
    required String name,
    required String time,
    required String duration,
    required IconData icon,
    required Color iconColor,
    required String type,
    bool isAvatarText = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              isAvatarText
                  ? Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: kSecondaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: kSecondary,
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.network(
                        'https://i.pravatar.cc/150?img=${name.contains("Sơn") ? 11 : 5}',
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: kOnSurface,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(icon, color: iconColor, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        "$type • $time",
                        style: const TextStyle(fontSize: 12, color: kSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                duration,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: kOnSurfaceVariant,
                ),
              ),
              const Text(
                "HOÀN TẤT",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: kOutline,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMissedCallCard({required String name, required String time}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: const Border(left: BorderSide(color: kTertiary, width: 4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.network(
                  'https://i.pravatar.cc/150?img=5',
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: kOnSurface,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.call_missed_rounded,
                        color: kTertiary,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "BỎ LỠ LÚC $time",
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: kTertiary,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kTertiaryContainer.withValues(alpha: 0.1),
              foregroundColor: kTertiary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () {},
            child: const Text(
              "Gọi lại",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagingStats() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            "Hoạt động nhắn tin",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: kOnSurface,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kSurfaceContainerLow,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.sms_rounded, color: kPrimary, size: 32),
                    SizedBox(height: 12),
                    Text(
                      "12 Tin nhắn",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: kOnSurface,
                      ),
                    ),
                    Text(
                      "Gửi trong tuần này",
                      style: TextStyle(fontSize: 12, color: kSecondary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kSecondaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.video_call_rounded, color: kSecondary, size: 32),
                    SizedBox(height: 12),
                    Text(
                      "4 Video call",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: kOnSurface,
                      ),
                    ),
                    Text(
                      "Chất lượng cao",
                      style: TextStyle(fontSize: 12, color: kSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGlassBottomNav() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 40,
                  offset: const Offset(0, -10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavItem(Icons.home_rounded, 'Trang chủ', false),
                _buildNavItem(
                  Icons.notifications_rounded,
                  'Thông báo',
                  true,
                ), // Đang chọn Tab Thông báo
                _buildNavItem(
                  Icons.calendar_today_rounded,
                  'Lịch trình',
                  false,
                ),
                _buildNavItem(Icons.settings_rounded, 'Cài đặt', false),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isSelected) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        isSelected
            ? Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: kPrimaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Icon(icon, color: kSecondary, size: 24),
              ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: isSelected ? kPrimaryContainer : kSecondary,
          ),
        ),
      ],
    );
  }
}

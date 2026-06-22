import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// --- IMPORT CÁC MÀN HÌNH THEO CẤU TRÚC CHỨC NĂNG MỚI ---
import 'home/carer_dashboard_screen.dart';
import 'monitoring/ai_health_diagnostic_report.dart';
import 'management/medication_history_screen.dart';
import 'alerts/notification_center_screen.dart';
import 'setting_screen.dart';

class MainCarerLayout extends StatefulWidget {
  const MainCarerLayout({super.key});

  @override
  State<MainCarerLayout> createState() => _MainCarerLayoutState();
}

class _MainCarerLayoutState extends State<MainCarerLayout> {
  int _currentIndex = 0;
  DateTime? _lastBackPressed;

  // Sử dụng đúng tên Class đã được khai báo trong các file
  final List<Widget> _screens = [
    const CarerDashboardScreen(), // Dashboard
    const HealthDiagnosisScreen(), // AI Analytics (Tên class trong ai_health_diagnostic_report.dart)
    const HistoryScreen(
      embeddedInTab: true,
    ), // Medication History (Tên class trong medication_history_screen.dart)
    const NotificationScreen(), // Alerts (Tên class trong notification_center_screen.dart)
    const SettingsScreen(), // Settings
  ];

  static const Color kPrimary = Color(0xFF025082);
  static const Color kInactive = Color(0xFF54615A);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPressed();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FB),
        body: IndexedStack(index: _currentIndex, children: _screens),
        extendBody: true,
        bottomNavigationBar: _buildModernBottomNav(),
      ),
    );
  }

  Widget _buildModernBottomNav() {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildNavItem(
                icon: Icons.home_rounded,
                label: "Trang chủ",
                index: 0,
              ),
            ),
            Expanded(
              child: _buildNavItem(
                icon: Icons.analytics_rounded,
                label: "Báo cáo",
                index: 1,
              ),
            ),
            Expanded(
              child: _buildNavItem(
                icon: Icons.history_rounded,
                label: "Lịch thuốc",
                index: 2,
              ),
            ),
            Expanded(
              child: _buildNavItem(
                icon: Icons.notifications_active_rounded,
                label: "Cảnh báo",
                index: 3,
              ),
            ),
            Expanded(
              child: _buildNavItem(
                icon: Icons.person_rounded,
                label: "Cài đặt",
                index: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
  }) {
    bool isSelected = _currentIndex == index;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _currentIndex = index);
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: double.infinity,
        height: 60,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? kPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : kInactive, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : kInactive,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleBackPressed() {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return;
    }

    final now = DateTime.now();
    if (_lastBackPressed == null ||
        now.difference(_lastBackPressed!) > const Duration(seconds: 2)) {
      _lastBackPressed = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Nhấn Back lần nữa để thoát ứng dụng.'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    SystemNavigator.pop();
  }
}

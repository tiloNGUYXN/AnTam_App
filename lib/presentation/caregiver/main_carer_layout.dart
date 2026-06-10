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

  // Sử dụng đúng tên Class đã được khai báo trong các file
  final List<Widget> _screens = [
    const CarerDashboardScreen(), // Dashboard
    const HealthDiagnosisScreen(), // AI Analytics (Tên class trong ai_health_diagnostic_report.dart)
    const HistoryScreen(), // Medication History (Tên class trong medication_history_screen.dart)
    const NotificationScreen(), // Alerts (Tên class trong notification_center_screen.dart)
    const SettingsScreen(), // Settings
  ];

  static const Color kPrimary = Color(0xFF025082);
  static const Color kInactive = Color(0xFF54615A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      body: IndexedStack(index: _currentIndex, children: _screens),
      extendBody: true,
      bottomNavigationBar: _buildModernBottomNav(),
    );
  }

  Widget _buildModernBottomNav() {
    return Container(
      height: 95,
      padding: const EdgeInsets.only(left: 10, right: 10, bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 30,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(
            child: _buildNavItem(
              icon: Icons.home_rounded,
              label: "Home",
              index: 0,
            ),
          ),
          Expanded(
            child: _buildNavItem(
              icon: Icons.analytics_rounded,
              label: "Analytic",
              index: 1,
            ),
          ),
          Expanded(
            child: _buildNavItem(
              icon: Icons.history_rounded,
              label: "History",
              index: 2,
            ),
          ),
          Expanded(
            child: _buildNavItem(
              icon: Icons.notifications_active_rounded,
              label: "SOS",
              index: 3,
            ),
          ),
          Expanded(
            child: _buildNavItem(
              icon: Icons.person_rounded,
              label: "Setting",
              index: 4,
            ),
          ),
        ],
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
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? kPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : kInactive, size: 26),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : kInactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// --- IMPORT CÁC MÀN HÌNH THEO CẤU TRÚC CHỨC NĂNG MỚI (SỬ DỤNG PACKAGE IMPORT) ---
import 'package:ungdung_antam/presentation/elder/home/elder_main_screen.dart';
import 'package:ungdung_antam/presentation/elder/health/vitals_entry_screen.dart';
import 'package:ungdung_antam/presentation/elder/reminders/medication_schedule_view.dart';
import 'package:ungdung_antam/presentation/elder/sos/sos_trigger_screen.dart';
import 'package:ungdung_antam/presentation/shared/family_photo_screen.dart';

class MainElderLayout extends StatefulWidget {
  const MainElderLayout({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainElderLayout> createState() => _MainElderLayoutState();
}

class _MainElderLayoutState extends State<MainElderLayout> {
  late int _currentIndex;

  // 5 Tab chính dành cho Cha mẹ: Hiện đại, chữ to, dễ thao tác
  final List<Widget> _screens = [
    const ElderHomeScreen(), // Tab 0: Trang chủ & Lời chào
    const InputVitalsScreen(), // Tab 1: Ghi chỉ số sức khỏe
    const ScheduleScreen(), // Tab 2: Lịch uống thuốc
    const SOSScreen(), // Tab 3: Cấp cứu SOS
    const FamilyPhotosScreen(), // Tab 4: Album kỷ niệm gia đình
  ];

  // Màu sắc đặc trưng cho giao diện Cha mẹ (Xanh đậm tin cậy)
  static const Color kPrimary = Color(0xFF025082);
  static const Color kInactive = Color(0xFF54615A);

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _screens.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      body: IndexedStack(index: _currentIndex, children: _screens),
      extendBody: true,
      bottomNavigationBar: _buildElderBottomNav(),
    );
  }

  // --- THANH ĐIỀU HƯỚNG 5 TAB (GIỐNG GIAO DIỆN NGƯỜI CON) ---
  Widget _buildElderBottomNav() {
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
                icon: Icons.monitor_heart_rounded,
                label: "Sức khỏe",
                index: 1,
              ),
            ),
            Expanded(
              child: _buildNavItem(
                icon: Icons.medication_rounded,
                label: "Lịch thuốc",
                index: 2,
              ),
            ),
            Expanded(
              child: _buildNavItem(
                icon: Icons.emergency_rounded,
                label: "Cấp cứu",
                index: 3,
              ),
            ),
            Expanded(
              child: _buildNavItem(
                icon: Icons.photo_library_rounded,
                label: "Kỷ niệm",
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
}

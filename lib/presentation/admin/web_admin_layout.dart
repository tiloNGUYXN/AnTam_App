import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'views/admin_dashboard_view.dart';
import 'views/user_management_view.dart';
import 'views/health_data_management_view.dart';
import 'views/sos_alerts_history_view.dart';
import 'views/system_logs_view.dart';
import 'views/data_sync_management_view.dart';

class WebAdminLayout extends StatefulWidget {
  const WebAdminLayout({super.key});

  @override
  State<WebAdminLayout> createState() => _WebAdminLayoutState();
}

class _WebAdminLayoutState extends State<WebAdminLayout> {
  int _selectedIndex = 0;

  // Danh sách các màn hình quản trị hoàn thiện theo yêu cầu
  final List<Widget> _views = [
    const AdminDashboardView(), // Tab 0: Tổng quan & Giám sát
    const UserManagementView(), // Tab 1: Người dùng & Phân quyền
    const HealthDataManagementView(), // Tab 2: Quản lý Dữ liệu Sức khỏe
    const SOSAlertsHistoryView(), // Tab 3: Lịch sử SOS & Cảnh báo
    const SystemLogsView(), // Tab 4: Nhật ký hệ thống & thông báo
    const DataSyncManagementView(), // Tab 5: Đồng bộ dữ liệu & FCM
  ];

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kBackground = Color(0xFFF7F9FB);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Row(
        children: [
          // 1. SIDEBAR QUẢN TRỊ
          Container(
            width: 280,
            color: Colors.white,
            child: Column(
              children: [
                _buildSidebarHeader(),
                const SizedBox(height: 20),
                _buildSidebarItem(0, Icons.dashboard_rounded, "Tổng quan"),
                _buildSidebarItem(1, Icons.group_rounded, "Người dùng"),
                _buildSidebarItem(
                  2,
                  Icons.health_and_safety_rounded,
                  "Dữ liệu Sức khỏe",
                ),
                _buildSidebarItem(
                  3,
                  Icons.warning_amber_rounded,
                  "Lịch sử SOS",
                ),
                _buildSidebarItem(
                  4,
                  Icons.history_toggle_off_rounded,
                  "Nhật ký Hệ thống",
                ),
                _buildSidebarItem(
                  5,
                  Icons.settings_input_component_rounded,
                  "Đồng bộ Dữ liệu",
                ),
                const Spacer(),
                _buildLogoutButton(),
              ],
            ),
          ),

          // 2. NỘI DUNG CHÍNH (ĐIỀU HƯỚNG REAL-TIME)
          Expanded(
            child: IndexedStack(index: _selectedIndex, children: _views),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarHeader() {
    return const Padding(
      padding: EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Admin Portal",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: kPrimary,
            ),
          ),
          Text(
            "Kiểm soát & Giám sát",
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(int index, IconData icon, String label) {
    bool isActive = _selectedIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: isActive
              ? kPrimary.withValues(alpha: 0.05)
              : Colors.transparent,
          border: isActive
              ? const Border(right: BorderSide(color: kPrimary, width: 4))
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: isActive ? kPrimary : Colors.grey, size: 22),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? kPrimary : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: TextButton.icon(
        onPressed: () => FirebaseAuth.instance.signOut(),
        icon: const Icon(Icons.logout_rounded, color: Colors.red),
        label: const Text(
          "Đăng xuất Admin",
          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

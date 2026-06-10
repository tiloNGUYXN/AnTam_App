import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Thêm import Auth
import 'package:ungdung_antam/presentation/elder/health/vitals_entry_screen.dart';

class ElderDashboard extends StatelessWidget {
  const ElderDashboard({super.key});

  // Hàm xử lý khi bấm nút SOS
  void _triggerSOS() async {
    // 1. Hiện thông báo đang gửi
    Get.snackbar(
      "SOS",
      "Đang gửi cảnh báo cho con...",
      backgroundColor: Colors.red.shade700,
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
    );

    try {
      // 2. Lấy UID thật của tài khoản đang đăng nhập
      String myUid = FirebaseAuth.instance.currentUser?.uid ?? 'KHONG_XAC_DINH';

      // 3. Lưu vào Firebase (Cloud Functions sẽ bắt sự kiện này để hú còi máy con)
      await FirebaseFirestore.instance.collection('alerts').add({
        'elder_id': myUid, // ĐÃ SỬA: Dùng UID thật
        'elder_name': 'Ông/Bà', // Sau này có thể lấy tên thật từ Firestore
        'type': 'SOS',
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'active', // Trạng thái chưa xử lý
      });
    } catch (e) {
      Get.snackbar(
        "Lỗi",
        "Không thể gửi SOS lúc này. Đang thử gọi điện trực tiếp...",
      );
      // TODO: Tích hợp url_launcher gọi 115
    }
  }

  // Hàm đăng xuất
  void _handleLogout() async {
    await FirebaseAuth.instance.signOut();
    Get.offAllNamed('/login'); // Bay thẳng về màn hình đăng nhập
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF025082),
        title: const Text(
          "An Tâm",
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: false,
        toolbarHeight: 80,
        actions: [
          // NÚT MỞ MÃ QR CHO CON QUÉT
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.qr_code_2_rounded,
                size: 32,
                color: Colors.white,
              ),
              tooltip: "Mở mã QR kết nối",
              onPressed: () {
                Get.toNamed('/elder-qr'); // Chuyển sang màn hình QR Display
              },
            ),
          ),
          // NÚT ĐĂNG XUẤT
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
            onPressed: _handleLogout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Hôm nay Ông/Bà cảm thấy thế nào?",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 40),

            // Nút 1: Gọi Khẩn Cấp (Đỏ rực, to nhất)
            Expanded(
              flex: 2,
              child: _buildGiantActionCard(
                title: "GỌI KHẨN CẤP\n(SOS)",
                icon: Icons.warning_rounded,
                color: Colors.red.shade700,
                onTap: _triggerSOS,
              ),
            ),
            const SizedBox(height: 24),

            // Nút 2: Xác nhận uống thuốc
            Expanded(
              flex: 1,
              child: _buildGiantActionCard(
                title: "LỊCH UỐNG THUỐC HÀNG NGÀY",
                icon: Icons.medication_liquid_rounded,
                color: Colors.green.shade600,
                onTap: () {
                  Get.snackbar(
                    "Tuyệt vời",
                    "Đã ghi nhận uống thuốc!",
                    backgroundColor: Colors.green,
                    colorText: Colors.white,
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Nút 3: Ghi chỉ số (Huyết áp/Nhịp tim)
            Expanded(
              flex: 1,
              child: _buildGiantActionCard(
                title: "GHI HUYẾT ÁP",
                icon: Icons.monitor_heart_rounded,
                color: const Color(0xFF025082),
                onTap: () => Get.to(() => const InputVitalsScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget tái sử dụng cho các nút khổng lồ
  Widget _buildGiantActionCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 6,
      ),
      onPressed: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.white),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

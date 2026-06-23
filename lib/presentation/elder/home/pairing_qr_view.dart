import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:get/get.dart';

// Import màn hình trang chủ của ông bà để chuyển hướng sau khi kết nối xong
import 'package:ungdung_antam/presentation/elder/main_elder_layout.dart';

class QRDisplayScreen extends StatefulWidget {
  const QRDisplayScreen({super.key});

  @override
  State<QRDisplayScreen> createState() => _QRDisplayScreenState();
}

class _QRDisplayScreenState extends State<QRDisplayScreen> {
  String _linkingCode = "";
  bool _isLoading = true;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _pairingSubscription;

  // --- Bảng màu chuẩn từ Tailwind Config của bạn ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSurfaceLowest = Color(0xFFFFFFFF);

  @override
  void initState() {
    super.initState();
    _generateAndSaveCode(); // Vừa vào màn hình là tự động sinh mã ngay
  }

  @override
  void dispose() {
    _pairingSubscription?.cancel();
    super.dispose();
  }

  // --- HÀM TẠO MÃ NGẪU NHIÊN 6 CHỮ SỐ ---
  String _generateRandomCode() {
    const chars = '0123456789';
    Random rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(6, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))),
    );
  }

  // --- HÀM LƯU LÊN FIREBASE VÀ CHỜ KẾT NỐI (BẢN CÓ BẮT LỖI) ---
  Future<void> _generateAndSaveCode() async {
    setState(() => _isLoading = true);

    try {
      String elderId = FirebaseAuth.instance.currentUser?.uid ?? "";
      if (elderId.isEmpty) return;

      String newCode = _generateRandomCode();
      String deviceId = 'AT-${elderId.substring(0, 6).toUpperCase()}';

      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(elderId);
      final userSnapshot = await userRef.get();
      final oldCode = (userSnapshot.data()?['linking_code'] ?? '').toString();
      if (oldCode.isNotEmpty && oldCode != newCode) {
        await FirebaseFirestore.instance
            .collection('active_codes')
            .doc(oldCode)
            .delete()
            .catchError((_) {});
      }

      // 1. Lưu mã vào document của Ông bà trong Firestore
      await userRef.set({
        "device_id": deviceId,
        "linking_code": newCode,
        "pairing_status": "waiting",
        "pairing_code_updated_at": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 2. Tạo collection active_codes để người con quét
      await FirebaseFirestore.instance
          .collection('active_codes')
          .doc(newCode)
          .set({
            "elderId": elderId,
            "deviceId": deviceId,
            "createdAt": FieldValue.serverTimestamp(),
            "expiresAt": Timestamp.fromDate(
              DateTime.now().add(const Duration(minutes: 30)),
            ),
          });

      if (mounted) {
        setState(() {
          _linkingCode = newCode;
          _isLoading = false;
        });
      }

      // 3. Lắng nghe Firestore xem có ai quét chưa
      _pairingSubscription?.cancel();
      _pairingSubscription = FirebaseFirestore.instance
          .collection('users')
          .doc(elderId)
          .snapshots()
          .listen((snapshot) {
            if (snapshot.exists) {
              final data = snapshot.data();
              if (data != null && data.containsKey('linked_carer')) {
                // Sử dụng addPostFrameCallback để tránh lỗi !debugLocked
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    Get.offAll(() => const MainElderLayout());
                  }
                });
              }
            }
          });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Lỗi tạo mã: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: kSurface,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          "An Tâm Healthcare",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: kPrimary,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_rounded, color: kPrimary),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_rounded, color: kPrimary),
            onPressed: () {},
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    children: [
                      const SizedBox(height: 24),
                      const Text(
                        "Quét Mã QR để Kết Nối",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: kPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Sử dụng điện thoại của người thân để quét mã dưới đây và bắt đầu giám sát sức khỏe.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: kOnSurfaceVariant,
                          fontSize: 16,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 40),

                      // --- KHUNG QUÉT QR ---
                      _buildQRContainer(_linkingCode),

                      const SizedBox(height: 40),
                      _buildDivider("HOẶC"),
                      const SizedBox(height: 40),

                      // --- HIỂN THỊ MÃ ID THỦ CÔNG ---
                      _buildCodeDisplaySection(),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildQRContainer(String data) {
    return Container(
      width: 320,
      height: 320,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F6),
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 50,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kSurfaceLowest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            _buildCorner(top: 0, left: 0),
            _buildCorner(top: 0, right: 0),
            _buildCorner(bottom: 0, left: 0),
            _buildCorner(bottom: 0, right: 0),

            Center(
              child: QrImageView(
                data: 'ANTAM_PAIR:$data', // QR payload cho nguoi con quet
                version: QrVersions.auto,
                size: 200.0,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: kPrimary,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: kPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCorner({
    double? top,
    double? bottom,
    double? left,
    double? right,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border(
            top: top != null
                ? const BorderSide(color: kPrimary, width: 4)
                : BorderSide.none,
            bottom: bottom != null
                ? const BorderSide(color: kPrimary, width: 4)
                : BorderSide.none,
            left: left != null
                ? const BorderSide(color: kPrimary, width: 4)
                : BorderSide.none,
            right: right != null
                ? const BorderSide(color: kPrimary, width: 4)
                : BorderSide.none,
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(top == 0 && left == 0 ? 8 : 0),
            topRight: Radius.circular(top == 0 && right == 0 ? 8 : 0),
            bottomLeft: Radius.circular(bottom == 0 && left == 0 ? 8 : 0),
            bottomRight: Radius.circular(bottom == 0 && right == 0 ? 8 : 0),
          ),
        ),
      ),
    );
  }

  // --- THAY THẾ KHUNG NHẬP BẰNG KHUNG HIỂN THỊ MÃ ---
  Widget _buildCodeDisplaySection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F6),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            "Mã Kết Nối Của Bạn",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: kPrimary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: kSurfaceLowest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              _linkingCode, // Hiện mã số to đùng
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 36,
                letterSpacing: 12,
                color: kPrimary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Đọc mã này cho Người thân nhập vào ứng dụng nếu không thể quét được mã QR bằng Camera.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: kOnSurfaceVariant,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          _buildRefreshButton(), // Đổi nút "Xác nhận" thành nút "Làm mới mã"
        ],
      ),
    );
  }

  // --- NÚT LÀM MỚI MÃ (Đề phòng trường hợp mã bị lỗi/hết hạn) ---
  Widget _buildRefreshButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(colors: [kPrimary, kPrimaryContainer]),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed:
            _generateAndSaveCode, // Bấm vào đây để gọi lại hàm tạo mã mới
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              "Tạo Mã Mới",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(String text) {
    return Row(
      children: [
        const Expanded(child: Divider(thickness: 2, color: Color(0xFFE6E8EA))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: kOnSurfaceVariant,
              fontSize: 12,
              letterSpacing: 2,
            ),
          ),
        ),
        const Expanded(child: Divider(thickness: 2, color: Color(0xFFE6E8EA))),
      ],
    );
  }

  Widget _buildBottomNav() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24, left: 16, right: 16),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: kSurfaceLowest,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.home_outlined, "Trang chủ", false, () {
            Get.back();
          }),
          _buildNavItem(Icons.sensors_rounded, "Liên kết", true, () {}),
          _buildNavItem(Icons.notifications_outlined, "Cảnh báo", false, () {}),
          _buildNavItem(
            Icons.settings_accessibility_outlined,
            "Cài đặt",
            false,
            () {},
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    bool isActive,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 20 : 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isActive ? kPrimaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isActive ? Colors.white : kSecondary, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : kSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF54615A);
  static const Color kDanger = Color(0xFFBA1A1A);

  Future<void> _call(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _saveSupportRequest(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    await FirebaseFirestore.instance.collection('support_requests').add({
      'user_uid': user?.uid,
      'role': 'caregiver',
      'status': 'pending',
      'message': 'Người dùng yêu cầu hỗ trợ từ màn Cài đặt.',
      'created_at': FieldValue.serverTimestamp(),
    });

    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã gửi yêu cầu hỗ trợ.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kBackground,
        elevation: 0,
        foregroundColor: kPrimary,
        title: const Text(
          'Trợ giúp & Hỗ trợ',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHero(),
            const SizedBox(height: 20),
            _buildActionButton(
              icon: Icons.support_agent_rounded,
              title: 'Gửi yêu cầu hỗ trợ',
              subtitle: 'Lưu yêu cầu để quản trị viên kiểm tra và phản hồi.',
              color: kPrimary,
              onTap: () => _saveSupportRequest(context),
            ),
            const SizedBox(height: 12),
            _buildActionButton(
              icon: Icons.local_hospital_rounded,
              title: 'Gọi cấp cứu 115',
              subtitle: 'Dùng khi cha mẹ có dấu hiệu nguy hiểm hoặc SOS thật.',
              color: kDanger,
              onTap: () => _call('115'),
            ),
            const SizedBox(height: 24),
            const Text(
              'Hướng dẫn nhanh',
              style: TextStyle(
                color: kPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            _buildGuideTile(
              icon: Icons.qr_code_scanner_rounded,
              title: 'Liên kết cha mẹ',
              body:
                  'Vào Cài đặt, chọn Mã QR Kết nối rồi quét mã trên máy của cha mẹ.',
            ),
            _buildGuideTile(
              icon: Icons.emergency_share_rounded,
              title: 'Quản lý danh bạ SOS',
              body:
                  'Thêm người thân hoặc bác sĩ để người cao tuổi gọi nhanh khi có sự cố.',
            ),
            _buildGuideTile(
              icon: Icons.notifications_active_rounded,
              title: 'Tùy chỉnh thông báo',
              body:
                  'Bật cảnh báo SOS và nhắc nhở hằng ngày để nhận thông tin quan trọng.',
            ),
            _buildGuideTile(
              icon: Icons.map_rounded,
              title: 'Vùng an toàn',
              body:
                  'Thiết lập bán kính an toàn để nhận cảnh báo khi cha mẹ đi ra ngoài vùng.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kPrimary, kPrimaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.health_and_safety_rounded, color: Colors.white, size: 42),
          SizedBox(height: 14),
          Text(
            'An Tâm luôn ở đây để hỗ trợ',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Xem hướng dẫn nhanh hoặc gửi yêu cầu khi cần trợ giúp trong quá trình chăm sóc người thân.',
            style: TextStyle(color: Colors.white70, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: kOnSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: kOnSurfaceVariant,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuideTile({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: kPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: kOnSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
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
}

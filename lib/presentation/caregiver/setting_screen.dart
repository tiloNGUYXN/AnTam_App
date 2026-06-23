import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Đã mở comment để dùng đăng xuất
import 'package:ungdung_antam/presentation/auth/login_screen.dart';
import 'package:ungdung_antam/presentation/caregiver/help_support_screen.dart';
import 'package:ungdung_antam/presentation/caregiver/management/elder_profile_management_screen.dart';
import 'package:ungdung_antam/presentation/caregiver/management/sos_contacts_screen.dart';
import 'package:ungdung_antam/presentation/shared/qr_scanner_screen.dart';
import 'monitoring/geofencing_setup_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Trạng thái của các nút Switch
  bool _criticalAlerts = true;
  bool _dailyReminders = false;
  bool _isSavingNotificationSettings = false;
  String? _linkedElderDeviceId;

  // --- Bảng màu chuẩn từ thiết kế Tailwind ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kSurfaceLow = Color(0xFFF2F4F6);
  static const Color kSurfaceLowest = Color(0xFFFFFFFF);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryContainer = Color(0xFF8E2900);
  static const Color kError = Color(0xFFBA1A1A);

  @override
  void initState() {
    super.initState();
    _loadSettingsAndLinkedElder();
  }

  Future<void> _loadSettingsAndLinkedElder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data() ?? {};
      final settings = data['notification_settings'] as Map<String, dynamic>?;
      final linkedElders = data['linked_elders'] as List?;
      final linkedUids = data['linked_elder_uids'] as List?;

      String? elderDeviceId;
      if (linkedElders != null && linkedElders.isNotEmpty) {
        elderDeviceId = _normalizeDeviceId(linkedElders.first.toString());
      } else if (linkedUids != null && linkedUids.isNotEmpty) {
        final elderDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(linkedUids.first.toString())
            .get();
        final elderData = elderDoc.data() ?? {};
        elderDeviceId = _normalizeDeviceId(
          (elderData['device_id'] ?? linkedUids.first).toString(),
        );
      }

      if (!mounted) return;
      setState(() {
        _criticalAlerts = settings?['critical_alerts'] as bool? ?? true;
        _dailyReminders = settings?['daily_reminders'] as bool? ?? false;
        _linkedElderDeviceId = elderDeviceId;
      });
    } catch (e) {
      debugPrint('Loi tai cai dat nguoi con: $e');
    }
  }

  Future<void> _updateNotificationSetting(String key, bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      if (key == 'critical_alerts') _criticalAlerts = value;
      if (key == 'daily_reminders') _dailyReminders = value;
      _isSavingNotificationSettings = true;
    });

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'notification_settings': {
          'critical_alerts': _criticalAlerts,
          'daily_reminders': _dailyReminders,
          'updated_at': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Loi luu cai dat thong bao: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không lưu được tùy chỉnh thông báo')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingNotificationSettings = false);
    }
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('AT-')) return value.toUpperCase();
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    // HÀM BUILD CHỈ DÙNG ĐỂ GỌI GIAO DIỆN, KHÔNG CHỨA LOGIC KHAI BÁO HÀM KHÁC Ở TRONG NÀY
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kBackground,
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
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QRScannerScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_rounded, color: kPrimary),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          children: [
            _buildHeroProfile(),
            const SizedBox(height: 32),
            _buildQRPairingCard(),
            const SizedBox(height: 24),
            _buildElderProfileManagement(),
            const SizedBox(height: 24),
            _buildProfileInfo(),
            const SizedBox(height: 24),
            _buildNotificationSettings(),
            const SizedBox(height: 24),
            _buildSOSContacts(),
            const SizedBox(height: 32),
            _buildSecondaryActions(), // Nút Trợ giúp & Đăng xuất
            const SizedBox(height: 120),
          ],
        ),
      ),
    );
  }

  // ==================== CÁC COMPONENT GIAO DIỆN VÀ LOGIC ====================

  Widget _buildHeroProfile() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: kSurfaceLowest, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: const CircleAvatar(
                radius: 48,
                backgroundImage: NetworkImage(
                  'https://ui-avatars.com/api/?name=Tâm&background=025082&color=fff&size=200',
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: kPrimary,
                shape: BoxShape.circle,
                border: Border.all(color: kBackground, width: 2),
              ),
              child: const Icon(
                Icons.edit_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          "Cài đặt",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: kPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "An Tâm - Con • ID Thiết bị: AT-8824",
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildQRPairingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kPrimaryContainer,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: kPrimaryContainer.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.sensors_rounded, color: Color(0xFFCFE4FF)),
                  SizedBox(width: 12),
                  Text(
                    "Kết nối thiết bị Cha mẹ",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                "Liên kết ứng dụng với điện thoại của cha mẹ để theo dõi sức khỏe và nhận cảnh báo khẩn cấp.",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: kPrimary,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const QRScannerScreen()),
                  );
                },
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text(
                  "Mã QR Kết nối",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
          Positioned(
            right: -40,
            bottom: -40,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInfo() {
    return _buildSectionWrapper(
      icon: Icons.person_rounded,
      iconColor: kSecondary,
      title: "Thông tin Cá nhân",
      child: Column(
        children: [
          _buildInfoRow("HỌ VÀ TÊN", "Nguyễn Minh Tâm", true),
          const SizedBox(height: 16),
          _buildInfoRow("NGÀY SINH", "12 Thg 10 1990 (34 tuổi)", false),
        ],
      ),
    );
  }

  Widget _buildElderProfileManagement() {
    return _buildSectionWrapper(
      icon: Icons.family_restroom_rounded,
      iconColor: kPrimary,
      title: "Quản lý người thân",
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: kPrimary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.badge_outlined, color: kPrimary),
        ),
        title: const Text(
          "Hồ sơ cha mẹ đã liên kết",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: const Text(
          "Xem và cập nhật thông tin sức khỏe, liên hệ, địa chỉ",
          style: TextStyle(fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: kPrimary),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ElderProfileManagementScreen(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, bool isHighlighted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: kSurfaceLow,
            borderRadius: BorderRadius.circular(16),
            border: isHighlighted
                ? const Border(left: BorderSide(color: kPrimary, width: 4))
                : null,
          ),
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF191C1E),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationSettings() {
    return _buildSectionWrapper(
      icon: Icons.notifications_active_rounded,
      iconColor: kSecondary,
      title: "Tùy chỉnh Thông báo",
      child: Column(
        children: [
          _buildSwitchRow(
            title: "Cảnh báo khẩn cấp (SOS)",
            subtitle: "Âm báo mức tối đa khi có ngã hoặc nhịp tim bất thường",
            value: _criticalAlerts,
            onChanged: _isSavingNotificationSettings
                ? null
                : (val) => _updateNotificationSetting('critical_alerts', val),
          ),
          Divider(color: Colors.grey.shade200, height: 24, thickness: 1),
          _buildSwitchRow(
            title: "Nhắc nhở hàng ngày",
            subtitle: "Giờ uống thuốc và kiểm tra sức khỏe",
            value: _dailyReminders,
            onChanged: _isSavingNotificationSettings
                ? null
                : (val) => _updateNotificationSetting('daily_reminders', val),
          ),
          Divider(color: Colors.grey.shade200, height: 24, thickness: 1),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              "Thiết lập Vùng An Toàn",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            subtitle: const Text(
              "Nhận cảnh báo khi người thân ra khỏi vùng an toàn",
              style: TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right, color: kPrimary),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SafeZoneScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: kPrimary,
          inactiveThumbColor: Colors.grey.shade400,
          inactiveTrackColor: kSurfaceLow,
        ),
      ],
    );
  }

  Widget _buildSOSContacts() {
    final deviceId = _linkedElderDeviceId;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: kTertiaryContainer.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: kTertiaryContainer.withValues(alpha: 0.2),
          width: 2,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: kSurfaceLowest,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB59E).withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.emergency_share_rounded,
                        color: kTertiary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Danh bạ SOS",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: kTertiary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFDBD0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: deviceId == null || deviceId.isEmpty
                        ? null
                        : FirebaseFirestore.instance
                              .collection('emergency_contacts')
                              .where('device_id', isEqualTo: deviceId)
                              .snapshots(),
                    builder: (context, snapshot) {
                      final count = snapshot.data?.docs.length ?? 0;
                      return Text(
                        "ĐÃ LƯU $count",
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF842500),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (deviceId == null || deviceId.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kSurfaceLow,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Text(
                  'Chưa liên kết cha mẹ. Hãy quét mã QR để thêm danh bạ SOS.',
                  style: TextStyle(color: kSecondary, height: 1.35),
                ),
              )
            else
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('emergency_contacts')
                    .where('device_id', isEqualTo: deviceId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(color: kTertiary),
                    );
                  }
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: kSurfaceLow,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text(
                        'Chưa có liên hệ khẩn cấp. Hãy thêm người thân hoặc bác sĩ.',
                        style: TextStyle(color: kSecondary, height: 1.35),
                      ),
                    );
                  }
                  return Column(
                    children: docs.take(3).map((doc) {
                      final data = doc.data();
                      final name = (data['name'] ?? 'Liên hệ SOS').toString();
                      final relation = (data['relation'] ?? '').toString();
                      final phone = (data['phone'] ?? '').toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildContactItem(
                          name.isEmpty ? 'S' : name.characters.first,
                          relation.isEmpty ? name : '$name ($relation)',
                          phone,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: kTertiary,
                side: BorderSide(
                  color: kTertiaryContainer.withValues(alpha: 0.3),
                  width: 2,
                  style: BorderStyle.solid,
                ),
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EmergencyContactsScreen(),
                  ),
                );
                if (mounted) _loadSettingsAndLinkedElder();
              },
              icon: const Icon(Icons.person_add_rounded),
              label: const Text(
                "Quản lý Danh bạ SOS",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactItem(String avatar, String name, String phone) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kSurfaceLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: kTertiaryContainer,
            foregroundColor: Colors.white,
            child: Text(
              avatar,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  phone,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  // --- CỤM NÚT ĐĂNG XUẤT VÀ TRỢ GIÚP ĐỒNG BỘ GIAO DIỆN ---
  Widget _buildSecondaryActions() {
    return Column(
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: kSurfaceLow,
            foregroundColor: kSecondary,
            minimumSize: const Size(double.infinity, 60),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 0,
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
            );
          },
          icon: const Icon(Icons.help_outline_rounded, size: 24),
          label: const Text(
            "Trợ giúp & Hỗ trợ",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        const SizedBox(height: 16),
        // Nút đăng xuất được thiết kế lại: Nổi bật, chuyên nghiệp và đồng bộ
        Container(
          width: double.infinity,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: kError.withValues(alpha: 0.08),
            border: Border.all(color: kError.withValues(alpha: 0.2)),
          ),
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: kError,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () => _showLogoutDialog(),
            icon: const Icon(Icons.logout_rounded, size: 24),
            label: const Text(
              "Đăng xuất hệ thống",
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }

  // --- HÀM XỬ LÝ LOGIC ĐĂNG XUẤT VỚI DIALOG ĐỒNG BỘ ---
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: kError),
            SizedBox(width: 12),
            Text("Đăng xuất", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          "Bác có chắc chắn muốn thoát khỏi hệ thống An Tâm không?",
          style: TextStyle(fontSize: 15, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              "Hủy",
              style: TextStyle(color: kSecondary, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kError,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              if (!mounted) return;

              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (loadingContext) => const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                ),
              );

              await FirebaseAuth.instance.signOut();

              if (!mounted) return;
              Navigator.of(context, rootNavigator: true).pop();

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (routeContext) => const LoginScreen(),
                  ),
                  (route) => false,
                );
              });
            },
            child: const Text(
              "Đăng xuất",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // --- Hàm hỗ trợ tạo Thẻ (Card) bao bọc nội dung chung ---
  Widget _buildSectionWrapper({
    required IconData icon,
    required Color iconColor,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: kSurfaceLow,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: kSurfaceLowest,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8E6DC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: kPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            child,
          ],
        ),
      ),
    );
  }
}

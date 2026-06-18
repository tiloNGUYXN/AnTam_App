import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:ungdung_antam/presentation/caregiver/call_history_screen.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  String? _elderDeviceId;
  bool _loading = true;

  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kDanger = Color(0xFFBA1A1A);
  static const Color kWarning = Color(0xFFF57C00);
  static const Color kSuccess = Color(0xFF00A63E);

  @override
  void initState() {
    super.initState();
    _loadLinkedElder();
  }

  Future<void> _loadLinkedElder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final linked = doc.data()?['linked_elders'] as List?;
    if (!mounted) return;

    setState(() {
      _elderDeviceId = linked == null || linked.isEmpty
          ? null
          : _normalizeDeviceId(linked.first.toString());
      _loading = false;
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _alertsStream() {
    final deviceId = _elderDeviceId;
    if (deviceId == null) return null;

    return FirebaseFirestore.instance
        .collection('alerts')
        .where('device_id', isEqualTo: deviceId)
        .limit(80)
        .snapshots();
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Future<void> _markRead(String alertId) async {
    await FirebaseFirestore.instance.collection('alerts').doc(alertId).update({
      'isRead': true,
      'status': 'viewed',
      'readAt': FieldValue.serverTimestamp(),
    });
  }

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
      appBar: AppBar(
        backgroundColor: kBackground.withValues(alpha: 0.95),
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Thông báo',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: kPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Lịch sử cuộc gọi',
            icon: const Icon(Icons.call_rounded, color: kPrimary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CallHistoryScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _elderDeviceId == null
          ? const Center(child: Text('Chưa liên kết người cao tuổi.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _alertsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: kPrimary),
                  );
                }

                final alerts = [...snapshot.data?.docs ?? []];
                alerts.sort((a, b) {
                  final aData = a.data();
                  final bData = b.data();
                  final aDate =
                      _readDate(aData['timestamp'] ?? aData['createdAt']) ??
                      DateTime.fromMillisecondsSinceEpoch(0);
                  final bDate =
                      _readDate(bData['timestamp'] ?? bData['createdAt']) ??
                      DateTime.fromMillisecondsSinceEpoch(0);
                  return bDate.compareTo(aDate);
                });
                if (alerts.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Chưa có thông báo từ cha mẹ. Các cảnh báo SOS, vùng an toàn, thuốc và sức khỏe sẽ hiển thị tại đây.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final unread = alerts.where((doc) {
                  final data = doc.data();
                  final read = data['isRead'] as bool? ?? false;
                  final status = (data['status'] ?? '').toString();
                  return !read && status == 'pending';
                }).length;

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                  itemCount: alerts.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildHeader(alerts.length, unread);
                    }
                    return _buildAlertCard(alerts[index - 1]);
                  },
                );
              },
            ),
    );
  }

  Widget _buildHeader(int total, int unread) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFFD8E6DC),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_active, color: kPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thông báo từ cha mẹ',
                  style: TextStyle(
                    color: kOnSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$total thông báo • $unread chưa đọc',
                  style: const TextStyle(color: kOnSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final type = (data['type'] ?? '').toString();
    final title = (data['title'] ?? _titleForType(type)).toString();
    final message = (data['message'] ?? _messageForType(data)).toString();
    final level = (data['level'] ?? '').toString();
    final read = data['isRead'] as bool? ?? false;
    final status = (data['status'] ?? '').toString();
    final isUnread = !read && status == 'pending';
    final time = _readDate(data['timestamp'] ?? data['createdAt']);
    final color = _colorForAlert(type, level);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUnread ? color.withValues(alpha: 0.08) : kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isUnread ? color.withValues(alpha: 0.35) : Colors.transparent,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(_iconForType(type), color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: kOnSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (isUnread)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    color: kOnSurfaceVariant,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      time == null
                          ? 'Đang cập nhật'
                          : DateFormat('HH:mm • dd/MM/yyyy').format(time),
                      style: const TextStyle(
                        color: kOnSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (isUnread)
                      TextButton(
                        onPressed: () => _markRead(doc.id),
                        child: const Text('Đã đọc'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _titleForType(String type) {
    if (type == 'SOS_EMERGENCY') return 'Cảnh báo SOS';
    if (type == 'GEOFENCE_VIOLATION') return 'Ra khỏi vùng an toàn';
    if (type == 'missed_medication') return 'Quên uống thuốc';
    if (type == 'health_risk') return 'Cảnh báo sức khỏe';
    return 'Thông báo từ cha mẹ';
  }

  String _messageForType(Map<String, dynamic> data) {
    final elder = (data['elder_name'] ?? 'Người thân').toString();
    final type = (data['type'] ?? '').toString();
    if (type == 'SOS_EMERGENCY') return '$elder vừa gửi tín hiệu SOS.';
    if (type == 'GEOFENCE_VIOLATION') {
      return '$elder đã đi ra khỏi vùng an toàn.';
    }
    return 'Có cập nhật mới cần người con theo dõi.';
  }

  IconData _iconForType(String type) {
    if (type == 'SOS_EMERGENCY') return Icons.emergency_share_rounded;
    if (type == 'GEOFENCE_VIOLATION') return Icons.location_off_rounded;
    if (type == 'missed_medication') return Icons.medication_rounded;
    if (type == 'health_risk') return Icons.monitor_heart_rounded;
    return Icons.notifications_rounded;
  }

  Color _colorForAlert(String type, String level) {
    if (type == 'SOS_EMERGENCY' || level == 'emergency') return kDanger;
    if (type == 'GEOFENCE_VIOLATION' || level == 'danger') return kDanger;
    if (level == 'warning') return kWarning;
    return kSuccess;
  }
}

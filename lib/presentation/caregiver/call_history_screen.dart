import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class CallHistoryScreen extends StatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  String? _elderDeviceId;
  bool _loading = true;

  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kTertiary = Color(0xFF671B00);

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

  Stream<QuerySnapshot<Map<String, dynamic>>>? _callLogsStream() {
    final deviceId = _elderDeviceId;
    if (deviceId == null) return null;

    return FirebaseFirestore.instance
        .collection('call_logs')
        .where('device_id', isEqualTo: deviceId)
        .limit(80)
        .snapshots();
  }

  Future<void> _callAgain(Map<String, dynamic> data) async {
    final phone = (data['phone'] ?? '').toString();
    if (phone.isEmpty) return;

    await FirebaseFirestore.instance.collection('call_logs').add({
      'device_id': _elderDeviceId,
      'phone': phone,
      'contact_name': data['contact_name'] ?? 'Người thân',
      'direction': 'outgoing',
      'status': 'called_again',
      'source': 'call_history',
      'timestamp': FieldValue.serverTimestamp(),
    });

    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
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
        backgroundColor: kBackground,
        elevation: 0,
        iconTheme: const IconThemeData(color: kPrimary),
        title: const Text(
          'Lịch sử cuộc gọi',
          style: TextStyle(color: kPrimary, fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _elderDeviceId == null
          ? const Center(child: Text('Chưa liên kết người cao tuổi.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _callLogsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: kPrimary),
                  );
                }

                final logs = [...snapshot.data?.docs ?? []];
                logs.sort((a, b) {
                  final aDate =
                      _readDate(a.data()['timestamp']) ??
                      DateTime.fromMillisecondsSinceEpoch(0);
                  final bDate =
                      _readDate(b.data()['timestamp']) ??
                      DateTime.fromMillisecondsSinceEpoch(0);
                  return bDate.compareTo(aDate);
                });
                if (logs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Chưa có lịch sử cuộc gọi. Khi bạn gọi từ danh bạ SOS hoặc màn SOS, lịch sử sẽ xuất hiện ở đây.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final missed = logs.where((doc) {
                  final status = (doc.data()['status'] ?? '').toString();
                  return status.contains('missed');
                }).length;

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                  itemCount: logs.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildSummary(logs.length, missed);
                    }

                    final data = logs[index - 1].data();
                    return _buildCallCard(data);
                  },
                );
              },
            ),
    );
  }

  Widget _buildSummary(int total, int missed) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kPrimary, Color(0xFF025082)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          const Icon(Icons.call_rounded, color: Colors.white, size: 34),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Liên lạc với cha mẹ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$total cuộc gọi đã ghi nhận • $missed cuộc gọi nhỡ',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCallCard(Map<String, dynamic> data) {
    final direction = (data['direction'] ?? 'outgoing').toString();
    final status = (data['status'] ?? 'called').toString();
    final phone = (data['phone'] ?? '').toString();
    final name = (data['contact_name'] ?? data['elder_name'] ?? 'Người thân')
        .toString();
    final source = (data['source'] ?? '').toString();
    final time = _readDate(data['timestamp']);
    final isMissed = status.contains('missed');
    final icon = isMissed
        ? Icons.call_missed_rounded
        : direction == 'incoming'
        ? Icons.call_received_rounded
        : Icons.call_made_rounded;
    final color = isMissed ? kTertiary : const Color(0xFF00A63E);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: kOnSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    phone,
                    _labelForStatus(status),
                    if (source.isNotEmpty) _labelForSource(source),
                  ].where((item) => item.isNotEmpty).join(' • '),
                  style: const TextStyle(
                    color: kOnSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                time == null ? '--:--' : DateFormat('HH:mm').format(time),
                style: const TextStyle(
                  color: kOnSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              IconButton(
                tooltip: 'Gọi lại',
                icon: const Icon(Icons.call_rounded, color: kPrimary),
                onPressed: phone.isEmpty ? null : () => _callAgain(data),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _labelForStatus(String status) {
    if (status.contains('missed')) return 'Cuộc gọi nhỡ';
    if (status.contains('called_again')) return 'Gọi lại';
    if (status.contains('attempted')) return 'Đã bấm gọi';
    return 'Đã gọi';
  }

  String _labelForSource(String source) {
    if (source == 'sos_map') return 'Màn SOS';
    if (source == 'emergency_contacts') return 'Danh bạ SOS';
    if (source == 'call_history') return 'Lịch sử';
    return source;
  }
}

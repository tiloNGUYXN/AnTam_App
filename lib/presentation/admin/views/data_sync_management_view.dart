import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DataSyncManagementView extends StatelessWidget {
  const DataSyncManagementView({super.key});

  static const Color kPrimary = Color(0xFF00385E);
  static const collections = [
    'users',
    'families',
    'health_metrics',
    'health_records',
    'medications',
    'medication_history',
    'medication_logs',
    'appointments',
    'sos_events',
    'locations',
    'safe_zones',
    'alerts',
    'devices',
    'active_codes',
    'family_photos',
    'call_logs',
    'emergency_contacts',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Đồng bộ dữ liệu & FCM',
            style: TextStyle(
              color: kPrimary,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Giám sát dữ liệu thời gian thực, thiết bị đăng ký FCM và hàng đợi push notification.',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: Row(
              children: [
                Expanded(flex: 2, child: _buildCollectionsPanel()),
                const SizedBox(width: 24),
                Expanded(flex: 3, child: _buildDevicesPanel()),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(height: 230, child: _buildPendingPushPanel()),
        ],
      ),
    );
  }

  Widget _buildCollectionsPanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dữ liệu hệ thống',
            style: TextStyle(
              color: kPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.separated(
              itemCount: collections.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final name = collections[index];
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection(name)
                      .limit(500)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        trailing: const Text(
                          'Lỗi',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      );
                    }
                    final count = snapshot.data?.docs.length;
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.storage_rounded,
                        color: kPrimary,
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      trailing: Text(
                        count == null ? '...' : count.toString(),
                        style: const TextStyle(
                          color: kPrimary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDevicesPanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thiết bị FCM',
            style: TextStyle(
              color: kPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('devices')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _errorState(
                    'Không tải được thiết bị FCM.',
                    snapshot.error,
                  );
                }
                final devices = [...snapshot.data?.docs ?? []];
                devices.sort((a, b) {
                  final aData = a.data();
                  final bData = b.data();
                  final aDate = _readDate(
                    aData['updatedAt'] ?? aData['updated_at'],
                  );
                  final bDate = _readDate(
                    bData['updatedAt'] ?? bData['updated_at'],
                  );
                  return (bDate ?? DateTime.fromMillisecondsSinceEpoch(0))
                      .compareTo(
                        aDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                      );
                });
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (devices.isEmpty) {
                  return const Center(child: Text('Chưa có thiết bị FCM.'));
                }
                return ListView.separated(
                  itemCount: devices.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final data = devices[index].data();
                    final token = (data['fcmToken'] ?? '').toString();
                    final updated = _readDate(data['updatedAt']);
                    return ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFD8E6DC),
                        child: Icon(
                          Icons.phone_android_rounded,
                          color: kPrimary,
                        ),
                      ),
                      title: Text(data['uid']?.toString() ?? devices[index].id),
                      subtitle: Text(
                        [
                          'Platform: ${data['platform'] ?? 'unknown'}',
                          if (updated != null)
                            'Updated: ${DateFormat('HH:mm dd/MM/yyyy').format(updated)}',
                          'Token: ${token.isEmpty ? 'missing' : '${token.substring(0, token.length > 18 ? 18 : token.length)}...'}',
                        ].join('\n'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingPushPanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
<<<<<<< HEAD
              Icon(Icons.send_rounded, color: kPrimary),
=======
              Icon(Icons.outbox_rounded, color: kPrimary),
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e
              SizedBox(width: 10),
              Text(
                'Hàng đợi thông báo đẩy',
                style: TextStyle(
                  color: kPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('alerts')
                  .where('status', isEqualTo: 'pending')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _errorState(
                    'Không tải được hàng đợi thông báo.',
                    snapshot.error,
                  );
                }
                final alerts = snapshot.data?.docs ?? [];
                if (alerts.isEmpty) {
                  return const Center(child: Text('Không có alert pending.'));
                }
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: alerts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final doc = alerts[index];
                    final data = doc.data();
                    return Container(
                      width: 320,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (data['title'] ?? data['type'] ?? 'Alert')
                                .toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (data['message'] ?? data['elder_name'] ?? '')
                                .toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              _smallChip(
                                data['pushQueued'] == true
                                    ? 'Queued'
                                    : 'Not queued',
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () => _queuePush(doc.id),
                                child: const Text('Queue FCM'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _queuePush(String alertId) async {
    await FirebaseFirestore.instance.collection('alerts').doc(alertId).set({
      'pushQueued': true,
      'pushQueuedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await FirebaseFirestore.instance.collection('system_logs').add({
      'action': 'queue_fcm_push',
      'target_id': alertId,
      'message': 'Admin queue FCM cho alert $alertId',
      'level': 'info',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Widget _smallChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: kPrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _errorState(String message, Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          '$message\n$error',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

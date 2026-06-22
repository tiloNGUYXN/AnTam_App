import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SystemLogsView extends StatelessWidget {
  const SystemLogsView({super.key});

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kDanger = Color(0xFFBA1A1A);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nhật ký Hệ thống & Thông báo',
            style: TextStyle(
              color: kPrimary,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Theo dõi hoạt động quản trị, alert, call log và trạng thái push notification.',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: Row(
              children: [
                Expanded(child: _buildSystemLogs()),
                const SizedBox(width: 24),
                Expanded(child: _buildNotificationLogs()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemLogs() {
    return _panel(
      title: 'Hoạt động hệ thống',
      icon: Icons.history_toggle_off_rounded,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('system_logs')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _errorState(
              'Không tải được nhật ký hệ thống.',
              snapshot.error,
            );
          }
          final docs = [...snapshot.data?.docs ?? []];
          docs.sort((a, b) => _sortByTime(b.data(), a.data()));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (docs.isEmpty) {
            return const Center(child: Text('Chưa có nhật ký quản trị.'));
          }
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final data = docs[index].data();
              return _logTile(
                icon: Icons.admin_panel_settings_rounded,
                color: kPrimary,
                title: (data['action'] ?? 'system').toString(),
                message: (data['message'] ?? '').toString(),
                time: _readDate(data['timestamp']),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationLogs() {
    return _panel(
      title: 'Thông báo & cảnh báo',
      icon: Icons.notifications_active_rounded,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('alerts').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _errorState(
              'Không tải được thông báo/cảnh báo.',
              snapshot.error,
            );
          }
          final docs = [...snapshot.data?.docs ?? []];
          docs.sort((a, b) => _sortByTime(b.data(), a.data()));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (docs.isEmpty) {
            return const Center(child: Text('Chưa có cảnh báo/thông báo.'));
          }
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final type = (data['type'] ?? 'notification').toString();
              final isDanger =
                  type == 'SOS_EMERGENCY' ||
                  type == 'GEOFENCE_VIOLATION' ||
                  data['level'] == 'danger' ||
                  data['level'] == 'emergency';
              return _logTile(
                icon: isDanger
                    ? Icons.warning_amber_rounded
                    : Icons.notifications_rounded,
                color: isDanger ? kDanger : Colors.green,
                title: (data['title'] ?? type).toString(),
                message: (data['message'] ?? data['location'] ?? '').toString(),
                time: _eventTime(data),
                trailing: _chip((data['status'] ?? 'pending').toString()),
              );
            },
          );
        },
      ),
    );
  }

  Widget _panel({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: kPrimary),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: kPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _logTile({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    DateTime? time,
    Widget? trailing,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.1),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(
        [
          if (message.isNotEmpty) message,
          if (time != null) DateFormat('HH:mm - dd/MM/yyyy').format(time),
        ].join('\n'),
      ),
      trailing: trailing,
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  int _sortByTime(Map<String, dynamic> newer, Map<String, dynamic> older) {
    final a = _eventTime(newer) ?? DateTime.fromMillisecondsSinceEpoch(0);
    final b = _eventTime(older) ?? DateTime.fromMillisecondsSinceEpoch(0);
    return a.compareTo(b);
  }

  DateTime? _eventTime(Map<String, dynamic> data) {
    return _readDate(
      data['timestamp'] ??
          data['createdAt'] ??
          data['created_at'] ??
          data['updatedAt'] ??
          data['updated_at'],
    );
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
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
}

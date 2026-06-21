import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HealthDataManagementView extends StatelessWidget {
  const HealthDataManagementView({super.key});

  static const Color kPrimary = Color(0xFF00385E);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Quản lý Dữ liệu Sức khỏe",
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Giám sát chỉ số sinh tồn của toàn bộ người dùng hệ thống.",
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 40),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('health_metrics')
                    .limit(500)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _buildErrorState(snapshot.error);
                  }

                  final docs = (snapshot.data?.docs ?? []).toList()
                    ..sort((a, b) {
                      final aTime = _metricTime(a.data());
                      final bTime = _metricTime(b.data());
                      return (bTime ?? DateTime.fromMillisecondsSinceEpoch(0))
                          .compareTo(
                            aTime ?? DateTime.fromMillisecondsSinceEpoch(0),
                          );
                    });

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text("Chưa có dữ liệu sức khỏe nào."),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(24),
                    itemCount: docs.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      return _buildHealthTile(docs[index]);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthTile(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final measuredAt = _metricTime(data);
    final timeStr = measuredAt == null
        ? 'N/A'
        : DateFormat('HH:mm - dd/MM/yyyy').format(measuredAt);
    final deviceId = _readText(data, const [
      'device_id',
      'deviceId',
      'elder_uid',
      'elderId',
    ], fallback: doc.id);
    final source = _readText(data, const ['source'], fallback: 'Không rõ');
    final note = _readText(data, const ['note', 'notes', 'symptom_note']);
    final attachments = data['attachments'];
    final attachmentCount = attachments is List ? attachments.length : 0;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 10),
      leading: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: _riskColor(data).withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.favorite_rounded, color: _riskColor(data)),
      ),
      title: Text(
        "Thiết bị/người dùng: $deviceId",
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          [
            "Thời gian: $timeStr",
            "Nguồn: $source",
            if (attachmentCount > 0) "Đính kèm: $attachmentCount file",
            if (note.isNotEmpty) "Ghi chú: $note",
          ].join('\n'),
        ),
      ),
      trailing: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          _buildMetricChip(
            "Huyết áp",
            "${_metricValue(data, const ['systolic'])}/${_metricValue(data, const ['diastolic'])}",
            Colors.blue,
          ),
          _buildMetricChip(
            "Nhịp tim",
            "${_metricValue(data, const ['heart_rate', 'heartRate'])} BPM",
            Colors.orange,
          ),
          _buildMetricChip(
            "SpO2",
            "${_metricValue(data, const ['spo2'])}%",
            Colors.green,
          ),
          _buildMetricChip(
            "Đường",
            _metricValue(data, const ['blood_sugar', 'bloodSugar']),
            Colors.purple,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricChip(String label, String value, Color color) {
    return Container(
      constraints: const BoxConstraints(minWidth: 84),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Không tải được dữ liệu sức khỏe.\n$error',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }

  DateTime? _metricTime(Map<String, dynamic> data) {
    return _readDate(
      data['measured_at'] ??
          data['timestamp'] ??
          data['createdAt'] ??
          data['created_at'] ??
          data['updatedAt'],
    );
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _metricValue(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return _formatNum(value);
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '--';
  }

  String _formatNum(num value) {
    if (value % 1 == 0) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }

  String _readText(
    Map<String, dynamic> data,
    List<String> keys, {
    String fallback = '',
  }) {
    for (final key in keys) {
      final value = data[key]?.toString().trim();
      if (value != null && value.isNotEmpty && value != 'null') {
        return value;
      }
    }
    return fallback;
  }

  Color _riskColor(Map<String, dynamic> data) {
    final level = _readText(data, const [
      'riskLevel',
      'risk_level',
      'level',
    ]).toLowerCase();
    if (level == 'danger' || level == 'emergency') return Colors.red;
    if (level == 'warning') return Colors.orange;
    return kPrimary;
  }
}

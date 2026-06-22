import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SOSAlertsHistoryView extends StatelessWidget {
  const SOSAlertsHistoryView({super.key});

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kDanger = Color(0xFF93000A);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Lịch sử Cảnh báo SOS",
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Nhật ký chi tiết các yêu cầu cứu trợ và vi phạm vùng an toàn.",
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
                    .collection('alerts')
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
                      final aTime = _alertTime(a.data());
                      final bTime = _alertTime(b.data());
                      return (bTime ?? DateTime.fromMillisecondsSinceEpoch(0))
                          .compareTo(
                            aTime ?? DateTime.fromMillisecondsSinceEpoch(0),
                          );
                    });

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text("Chưa có nhật ký cảnh báo nào."),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(24),
                    itemCount: docs.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      return _buildAlertTile(context, docs[index]);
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

  Widget _buildAlertTile(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final timestamp = _alertTime(data);
    final timeStr = timestamp == null
        ? 'N/A'
        : DateFormat('HH:mm - dd/MM/yyyy').format(timestamp);
    final type = _readText(data, const ['type'], fallback: 'UNKNOWN');
    final title = _readText(data, const ['title'], fallback: _titleFor(type));
    final message = _readText(data, const ['message']);
    final elderName = _readText(data, const [
      'elder_name',
      'elderName',
      'elder_id',
      'elderId',
      'elder_uid',
    ], fallback: 'Người dùng');
    final location = _locationText(data);
    final status = _readText(data, const ['status'], fallback: 'pending');
    final isSOS = _isSos(type);
    final color = isSOS ? kDanger : Colors.orange;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      leading: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          isSOS ? Icons.emergency_rounded : Icons.location_off_rounded,
          color: color,
        ),
      ),
      title: Text(
        "$elderName - $title",
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          [
            if (message.isNotEmpty) message,
            if (location.isNotEmpty) "Vị trí: $location",
            "Thời gian: $timeStr",
            "Loại: $type",
          ].join('\n'),
        ),
      ),
      trailing: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _buildStatusChip(status),
          if (status == 'pending' || status == 'active')
            TextButton(
              onPressed: () => _updateStatus(doc.id, 'viewed'),
              child: const Text('Đã xem'),
            ),
          if (status != 'resolved')
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _updateStatus(doc.id, 'resolved'),
              child: const Text('Xử lý'),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    final normalized = status.toLowerCase();
    final color = normalized == 'pending' || normalized == 'active'
        ? kDanger
        : normalized == 'resolved'
        ? Colors.green
        : Colors.grey.shade700;
    final label = normalized == 'pending' || normalized == 'active'
        ? "CHƯA XỬ LÝ"
        : normalized == 'resolved'
        ? "ĐÃ XỬ LÝ"
        : "ĐÃ XEM";
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: normalized == 'pending' ? 1 : 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: normalized == 'pending' || normalized == 'active'
              ? Colors.white
              : color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Không tải được cảnh báo.\n$error',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }

  Future<void> _updateStatus(String alertId, String status) {
    final data = <String, dynamic>{
      'status': status,
      'isRead': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (status == 'resolved') {
      data['resolvedAt'] = FieldValue.serverTimestamp();
    } else {
      data['readAt'] = FieldValue.serverTimestamp();
    }
    return FirebaseFirestore.instance
        .collection('alerts')
        .doc(alertId)
        .set(data, SetOptions(merge: true));
  }

  bool _isSos(String type) {
    final value = type.toLowerCase();
    return value.contains('sos') || value.contains('emergency');
  }

  String _titleFor(String type) {
    if (_isSos(type)) return 'Yêu cầu Cấp cứu';
    return 'Vi phạm vùng an toàn';
  }

  String _locationText(Map<String, dynamic> data) {
    final location = _readText(data, const ['location', 'address']);
    if (location.isNotEmpty) return location;
    final lat = data['latitude'];
    final lng = data['longitude'];
    if (lat is num && lng is num) {
      return '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
    }
    return '';
  }

  DateTime? _alertTime(Map<String, dynamic> data) {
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
}

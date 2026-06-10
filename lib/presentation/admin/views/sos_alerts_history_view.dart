import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('alerts')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text("Chưa có nhật ký cảnh báo nào."),
                    );
                  }

                  final docs = snapshot.data!.docs;

                  return ListView.separated(
                    padding: const EdgeInsets.all(24),
                    itemCount: docs.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final data = docs[index].data() as Map<String, dynamic>;
                      final timestamp = (data['timestamp'] as Timestamp?)
                          ?.toDate();
                      final timeStr = timestamp != null
                          ? DateFormat('HH:mm - dd/MM/yyyy').format(timestamp)
                          : 'N/A';
                      final type = data['type'] ?? 'UNKNOWN';
                      final isSOS = type == 'SOS_EMERGENCY';

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        leading: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: isSOS
                                ? kDanger.withValues(alpha: 0.1)
                                : Colors.orange.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isSOS
                                ? Icons.emergency_rounded
                                : Icons.location_off_rounded,
                            color: isSOS ? kDanger : Colors.orange,
                          ),
                        ),
                        title: Text(
                          "${data['elder_name'] ?? 'Người dùng'} - ${isSOS ? 'Yêu cầu Cấp cứu' : 'Vi phạm vùng an toàn'}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              "Vị trí: ${data['location'] ?? 'Đang xác định...'}",
                            ),
                            Text("Thời gian: $timeStr"),
                          ],
                        ),
                        trailing: _buildStatusChip(data['status'] ?? 'pending'),
                      );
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

  Widget _buildStatusChip(String status) {
    bool isPending = status == 'pending';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isPending ? kDanger : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isPending ? "CHƯA XỬ LÝ" : "ĐÃ XEM",
        style: TextStyle(
          color: isPending ? Colors.white : Colors.grey.shade700,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

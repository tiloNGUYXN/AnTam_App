import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminDashboardView extends StatelessWidget {
  const AdminDashboardView({super.key});

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSuccess = Color(0xFF2ECC71);
  static const Color kDanger = Color(0xFF93000A);
  static const Color kDangerBg = Color(0xFFFFDAD6);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 40),
          _buildTopKPIs(),
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _buildChartSection()),
              const SizedBox(width: 32),
              Expanded(flex: 1, child: _buildSOSHistory()),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildQRManagement()),
              const SizedBox(width: 32),
              Expanded(child: _buildSystemNodes()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Tổng quan Hệ thống",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: kPrimary,
          ),
        ),
        SizedBox(height: 4),
        Text(
          "Giám sát thời gian thực & Sức khỏe hệ sinh thái",
          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildTopKPIs() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, usersSnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('alerts').snapshots(),
          builder: (context, alertsSnapshot) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('health_metrics')
                  .limit(500)
                  .snapshots(),
              builder: (context, healthSnapshot) {
                final users = usersSnapshot.data?.docs ?? [];
                final alerts = alertsSnapshot.data?.docs ?? [];
                final healthCount = healthSnapshot.data?.docs.length ?? 0;
                final pendingSos = alerts.where((doc) {
                  final data = doc.data();
                  return data['type'] == 'SOS_EMERGENCY' &&
                      data['status'] == 'pending';
                }).length;
                final syncCollectionsLoaded =
                    usersSnapshot.hasData &&
                    alertsSnapshot.hasData &&
                    healthSnapshot.hasData;

                return Row(
                  children: [
                    _buildKPICard(
                      title: "Người dùng hệ thống",
                      value: users.length.toString(),
                      trend: "Realtime Firestore",
                      icon: Icons.diversity_3,
                      color: kPrimary,
                      isPrimary: true,
                    ),
                    const SizedBox(width: 24),
                    _buildKPICard(
                      title: "Bản ghi sức khỏe",
                      value: healthCount.toString(),
                      trend: syncCollectionsLoaded
                          ? "Đang đồng bộ"
                          : "Đang tải",
                      icon: Icons.sync_rounded,
                      color: const Color(0xFFD8E6DC),
                      valueColor: const Color(0xFF191C1E),
                    ),
                    const SizedBox(width: 24),
                    _buildKPICard(
                      title: "SOS Chờ xử lý",
                      value: pendingSos.toString().padLeft(2, '0'),
                      trend: pendingSos > 0 ? "Ưu tiên mức A" : "Ổn định",
                      icon: Icons.warning_rounded,
                      color: kDangerBg,
                      valueColor: kDanger,
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildKPICard({
    required String title,
    required String value,
    required String trend,
    required IconData icon,
    required Color color,
    Color? valueColor,
    bool isPrimary = false,
  }) {
    return Expanded(
      child: Container(
        height: 200,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  color: isPrimary ? Colors.white : const Color(0xFF54615A),
                  size: 32,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isPrimary
                        ? const Color(0xFF025082)
                        : kSuccess.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    trend,
                    style: TextStyle(
                      color: isPrimary ? Colors.white : kSuccess,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color:
                        valueColor ??
                        (isPrimary ? Colors.white : const Color(0xFF191C1E)),
                    height: 1,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: isPrimary
                        ? Colors.blueAccent
                        : const Color(0xFF54615A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartSection() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('medication_history')
          .limit(500)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final taken = docs
            .where((doc) => doc.data()['status'] == 'taken')
            .length;
        final total = docs.length;
        final percent = total == 0 ? 0 : ((taken / total) * 100).round();

        return Container(
          height: 380,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Tỷ lệ tuân thủ dùng thuốc",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$percent%',
                          style: const TextStyle(
                            color: kPrimary,
                            fontSize: 64,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '$taken/$total lần xác nhận đã uống thuốc',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSOSHistory() {
    return Container(
      height: 380,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 20,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Cảnh báo SOS gần đây",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('alerts')
                  .limit(20)
                  .snapshots(),
              builder: (context, snapshot) {
                final docs = [...snapshot.data?.docs ?? []];
                docs.sort((a, b) {
                  final aDate = _readDate(a.data()['timestamp']);
                  final bDate = _readDate(b.data()['timestamp']);
                  return (bDate ?? DateTime.fromMillisecondsSinceEpoch(0))
                      .compareTo(
                        aDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                      );
                });
                if (docs.isEmpty) {
                  return const Center(child: Text('Chưa có cảnh báo.'));
                }
                return ListView(
                  children: docs.take(5).map((doc) {
                    final data = doc.data();
                    final type = (data['type'] ?? '').toString();
                    final time = _readDate(data['timestamp']);
                    return _buildSOSLog(
                      '${data['elder_name'] ?? 'Người dùng'} - ${data['title'] ?? type}',
                      time == null ? 'N/A' : DateFormat('HH:mm').format(time),
                      type == 'SOS_EMERGENCY',
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Widget _buildSOSLog(String title, String time, bool isUrgent) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isUrgent ? kDanger : Colors.grey.shade400,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  time,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQRManagement() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        children: [
          const Icon(Icons.qr_code_2_rounded, size: 80, color: kPrimary),
          const SizedBox(width: 32),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Quản lý mã QR",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: kPrimary,
                  ),
                ),
                const Text(
                  "Tạo mã định danh cho thiết bị mới.",
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {},
                  child: const Text("Tạo mã mới"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemNodes() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Trạng thái Nodes",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                ),
              ),
              Icon(Icons.hub_rounded, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _buildNodeCard(
                "Firebase",
                "Online",
                Colors.grey.shade100,
                kPrimary,
              ),
              const SizedBox(width: 16),
              _buildNodeCard(
                "AI API",
                "24ms",
                const Color(0xFF8E2900),
                Colors.white,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNodeCard(
    String title,
    String value,
    Color bgColor,
    Color textColor,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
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
              Expanded(flex: 2, child: _buildMedicationCompliance()),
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
                if (usersSnapshot.hasError ||
                    alertsSnapshot.hasError ||
                    healthSnapshot.hasError) {
                  return _buildErrorState(
                    usersSnapshot.error ??
                        alertsSnapshot.error ??
                        healthSnapshot.error,
                  );
                }

                final users = usersSnapshot.data?.docs ?? [];
                final alerts = alertsSnapshot.data?.docs ?? [];
                final healthCount = healthSnapshot.data?.docs.length ?? 0;
                final pendingSos = alerts.where((doc) {
                  final data = doc.data();
                  return _isSos(_readText(data, const ['type'])) &&
                      _isPending(_readText(data, const ['status']));
                }).length;
                final loaded =
                    usersSnapshot.hasData &&
                    alertsSnapshot.hasData &&
                    healthSnapshot.hasData;

                return Row(
                  children: [
                    _buildKPICard(
                      title: "Người dùng hệ thống",
                      value: loaded ? users.length.toString() : "--",
                      trend: loaded ? "Realtime Firestore" : "Đang tải",
                      icon: Icons.diversity_3,
                      color: kPrimary,
                      isPrimary: true,
                    ),
                    const SizedBox(width: 24),
                    _buildKPICard(
                      title: "Bản ghi sức khỏe",
<<<<<<< HEAD
                      value: healthCount.toString(),
                      trend: syncCollectionsLoaded
                          ? "Đang đồng bộ"
                          : "Đang tải",
                      icon: Icons.sync_rounded,
=======
                      value: loaded ? healthCount.toString() : "--",
                      trend: loaded ? "health_metrics" : "Đang tải",
                      icon: Icons.monitor_heart_rounded,
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e
                      color: const Color(0xFFD8E6DC),
                      valueColor: const Color(0xFF191C1E),
                    ),
                    const SizedBox(width: 24),
                    _buildKPICard(
                      title: "SOS Chờ xử lý",
                      value: loaded
                          ? pendingSos.toString().padLeft(2, '0')
                          : "--",
                      trend: pendingSos > 0 ? "Cần xử lý" : "Ổn định",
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
                Flexible(
                  child: Container(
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isPrimary ? Colors.white : kSuccess,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: isPrimary
                        ? Colors.white.withValues(alpha: 0.72)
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

  Widget _buildMedicationCompliance() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('medication_history')
          .limit(500)
          .snapshots(),
<<<<<<< HEAD
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final taken = docs
            .where((doc) => doc.data()['status'] == 'taken')
            .length;
        final total = docs.length;
        final percent = total == 0 ? 0 : ((taken / total) * 100).round();
=======
      builder: (context, historySnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('medication_logs')
              .limit(500)
              .snapshots(),
          builder: (context, logsSnapshot) {
            final history = historySnapshot.data?.docs ?? [];
            final logs = logsSnapshot.data?.docs ?? [];
            final total = history.length + logs.length;
            final taken =
                history.where((doc) => _isTaken(doc.data())).length +
                logs.where((doc) => _isTaken(doc.data())).length;
            final missed =
                history.where((doc) => _isMissed(doc.data())).length +
                logs.where((doc) => _isMissed(doc.data())).length;
            final percent = total == 0 ? 0 : ((taken / total) * 100).round();
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e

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
<<<<<<< HEAD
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
=======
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
                        child: historySnapshot.hasError || logsSnapshot.hasError
                            ? _buildInlineError(
                                historySnapshot.error ?? logsSnapshot.error,
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    historySnapshot.hasData ||
                                            logsSnapshot.hasData
                                        ? '$percent%'
                                        : '--%',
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
                                  const SizedBox(height: 8),
                                  Text(
                                    '$missed lần bỏ lỡ/chưa xác nhận',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e
                    ),
                  ),
                ],
              ),
            );
          },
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
            "Cảnh báo gần đây",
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
                  .limit(50)
                  .snapshots(),
              builder: (context, snapshot) {
<<<<<<< HEAD
                final docs = [...snapshot.data?.docs ?? []];
                docs.sort((a, b) {
                  final aDate = _readDate(a.data()['timestamp']);
                  final bDate = _readDate(b.data()['timestamp']);
                  return (bDate ?? DateTime.fromMillisecondsSinceEpoch(0))
                      .compareTo(
                        aDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                      );
                });
=======
                if (snapshot.hasError) return _buildInlineError(snapshot.error);

                final docs = (snapshot.data?.docs ?? []).toList()
                  ..sort((a, b) {
                    final aDate = _entryTime(a.data());
                    final bDate = _entryTime(b.data());
                    return (bDate ?? DateTime.fromMillisecondsSinceEpoch(0))
                        .compareTo(
                          aDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                        );
                  });

>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e
                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      snapshot.connectionState == ConnectionState.waiting
                          ? 'Đang tải...'
                          : 'Chưa có cảnh báo.',
                    ),
                  );
                }

                return ListView(
                  children: docs.take(6).map((doc) {
                    final data = doc.data();
                    final type = _readText(data, const ['type']);
                    final time = _entryTime(data);
                    return _buildSOSLog(
                      '${_readText(data, const ['elder_name', 'elderName'], fallback: 'Người dùng')} - ${_readText(data, const ['title'], fallback: type)}',
                      time == null ? 'N/A' : DateFormat('HH:mm').format(time),
                      _isSos(type),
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('active_codes')
          .limit(100)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = (snapshot.data?.docs ?? []).toList()
          ..sort((a, b) {
            final aDate = _entryTime(a.data());
            final bDate = _entryTime(b.data());
            return (bDate ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(
              aDate ?? DateTime.fromMillisecondsSinceEpoch(0),
            );
          });
        final latest = docs.isEmpty ? null : docs.first;
        final expiresAt = latest == null
            ? null
            : _readDate(latest['expiresAt']);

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
                child: snapshot.hasError
                    ? _buildInlineError(snapshot.error)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Mã QR ghép nối",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: kPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.hasData
                                ? "${docs.length} mã đang hoạt động"
                                : "Đang tải mã ghép nối...",
                            style: const TextStyle(color: Colors.grey),
                          ),
                          if (latest != null) ...[
                            const SizedBox(height: 16),
                            Text(
                              "Mã mới nhất: ${latest.id}",
                              style: const TextStyle(
                                color: kPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (expiresAt != null)
                              Text(
                                "Hết hạn: ${DateFormat('HH:mm dd/MM').format(expiresAt)}",
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSystemNodes() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('devices').snapshots(),
      builder: (context, devicesSnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('locations')
              .snapshots(),
          builder: (context, locationsSnapshot) {
            final devices = devicesSnapshot.data?.docs ?? [];
            final locations = locationsSnapshot.data?.docs ?? [];
            final tokenCount = devices
                .where(
                  (doc) => _readText(doc.data(), const ['fcmToken']).isNotEmpty,
                )
                .length;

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
                        "Trạng thái dữ liệu",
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
                  if (devicesSnapshot.hasError || locationsSnapshot.hasError)
                    _buildInlineError(
                      devicesSnapshot.error ?? locationsSnapshot.error,
                    )
                  else
                    Row(
                      children: [
                        _buildNodeCard(
                          "Thiết bị FCM",
                          devicesSnapshot.hasData
                              ? "$tokenCount/${devices.length}"
                              : "--",
                          Colors.grey.shade100,
                          kPrimary,
                        ),
                        const SizedBox(width: 16),
                        _buildNodeCard(
                          "Vị trí live",
                          locationsSnapshot.hasData
                              ? locations.length.toString()
                              : "--",
                          const Color(0xFFD8E6DC),
                          const Color(0xFF191C1E),
                        ),
                      ],
                    ),
                ],
              ),
            );
          },
        );
      },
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

  Widget _buildErrorState(Object? error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: _buildInlineError(error),
    );
  }

  Widget _buildInlineError(Object? error) {
    return Text(
      'Không tải được dữ liệu.\n$error',
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.red),
    );
  }

  bool _isSos(String type) {
    final value = type.toLowerCase();
    return value.contains('sos') || value.contains('emergency');
  }

  bool _isPending(String status) {
    final value = status.toLowerCase();
    return value == 'pending' || value == 'active' || value == 'waiting';
  }

  bool _isTaken(Map<String, dynamic> data) {
    final status = _readText(data, const ['status']).toLowerCase();
    return status == 'taken' || data['is_confirmed'] == true;
  }

  bool _isMissed(Map<String, dynamic> data) {
    final status = _readText(data, const ['status']).toLowerCase();
    return status == 'missed' || status == 'not_taken' || status == 'skipped';
  }

  DateTime? _entryTime(Map<String, dynamic> data) {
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

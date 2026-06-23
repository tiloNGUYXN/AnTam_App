import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ungdung_antam/presentation/elder/health/vitals_entry_screen.dart';

class ElderHealthReportScreen extends StatefulWidget {
  const ElderHealthReportScreen({super.key});

  @override
  State<ElderHealthReportScreen> createState() =>
      _ElderHealthReportScreenState();
}

class _ElderHealthReportScreenState extends State<ElderHealthReportScreen> {
  static const Color kPrimary = Color(0xFF00385E);
  String? _deviceId;
  bool _isLoadingDevice = true;

  @override
  void initState() {
    super.initState();
    _loadDeviceId();
  }

  Future<void> _loadDeviceId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoadingDevice = false);
      return;
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data() ?? {};
    final deviceId = _normalizeDeviceId(
      (data['device_id'] ?? user.uid).toString(),
    );
    if ((data['device_id'] ?? '').toString().isEmpty) {
      await doc.reference.set({'device_id': deviceId}, SetOptions(merge: true));
    }

    if (!mounted) return;
    setState(() {
      _deviceId = deviceId;
      _isLoadingDevice = false;
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _healthMetricsStream() {
    final deviceId = _deviceId;
    if (deviceId == null) return null;
    return FirebaseFirestore.instance
        .collection('health_metrics')
        .where('device_id', isEqualTo: deviceId)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Báo Cáo Sức Khỏe",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
        ),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const InputVitalsScreen()),
          );
        },
        icon: const Icon(Icons.add_chart_rounded),
        label: const Text(
          'Cập nhật chỉ số',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoadingDevice
          ? const Center(child: CircularProgressIndicator())
          : _deviceId == null
          ? const Center(
              child: Text(
                "Chưa xác định được thiết bị.",
                style: TextStyle(fontSize: 20),
              ),
            )
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _healthMetricsStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      "Không tải được báo cáo: ${snapshot.error}",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = _sortDocs(snapshot.data!.docs).take(10).toList();
                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "Chưa có dữ liệu đo.",
                      style: TextStyle(fontSize: 20),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data();
                    return _buildLargeReportCard(data);
                  },
                );
              },
            ),
    );
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _sortDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final sorted = [...docs];
    sorted.sort((a, b) {
      final aDate =
          _readDate(a.data()) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate =
          _readDate(b.data()) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return sorted;
  }

  DateTime? _readDate(Map<String, dynamic> data) {
    final value = data['measured_at'] ?? data['timestamp'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  Widget _buildLargeReportCard(Map<String, dynamic> data) {
    final measuredAt = _readDate(data);
    final systolic = _metricText(data, const ['systolic']);
    final diastolic = _metricText(data, const ['diastolic']);
    final bloodPressure = systolic == '--' && diastolic == '--'
        ? '--'
        : '$systolic/$diastolic';
    final heartRate = _metricText(data, const ['heart_rate', 'heartRate']);
    final spo2 = _metricText(data, const ['spo2', 'spO2']);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kPrimary, width: 2),
      ),
      child: Column(
        children: [
          Text(
            "Ngày đo: ${_formatDate(measuredAt)}",
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Divider(height: 32),
          Wrap(
            spacing: 24,
            runSpacing: 20,
            alignment: WrapAlignment.spaceAround,
            children: [
              _buildStat("Huyết áp", bloodPressure, Colors.red),
              _buildStat("Nhịp tim", heartRate, Colors.orange),
              _buildStat("SpO2", spo2, Colors.green),
            ],
          ),
        ],
      ),
    );
  }

  String _metricText(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return value.round().toString();
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '--';
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Đang cập nhật';
    return value.toString().substring(0, 16);
  }

  Widget _buildStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 18, color: Colors.grey)),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}

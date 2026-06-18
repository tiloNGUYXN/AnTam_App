import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ungdung_antam/presentation/elder/health/vitals_entry_screen.dart';

class ElderHealthReportScreen extends StatelessWidget {
  const ElderHealthReportScreen({super.key});

  static const Color kPrimary = Color(0xFF00385E);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final deviceId = user != null
        ? 'AT-${user.uid.substring(0, 6).toUpperCase()}'
        : '';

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
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('health_metrics')
            .where('device_id', isEqualTo: deviceId)
            .orderBy('timestamp', descending: true)
            .limit(10)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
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
              final data = docs[index].data() as Map<String, dynamic>;
              return _buildLargeReportCard(data);
            },
          );
        },
      ),
    );
  }

  Widget _buildLargeReportCard(Map<String, dynamic> data) {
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
            "Ngày đo: ${data['timestamp']?.toDate().toString().substring(0, 16) ?? ''}",
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStat(
                "Huyết áp",
                "${data['systolic']}/${data['diastolic']}",
                Colors.red,
              ),
              _buildStat("Nhịp tim", "${data['heart_rate']}", Colors.orange),
            ],
          ),
        ],
      ),
    );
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

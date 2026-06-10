import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class CallLogsScreen extends StatelessWidget {
  const CallLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Lịch sử cuộc gọi & SOS"),
        backgroundColor: const Color(0xFF00385E),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(FirebaseAuth.instance.currentUser?.uid)
            .get(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final linkedElders = userSnapshot.data?['linked_elders'] as List?;
          if (linkedElders == null || linkedElders.isEmpty) {
            return const Center(child: Text("Chưa liên kết thiết bị."));
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('alerts')
                .where('device_id', isEqualTo: linkedElders[0])
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final logs = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  final data = logs[index].data() as Map<String, dynamic>;
                  final type = data['type'] ?? '';
                  final time = (data['timestamp'] as Timestamp?)?.toDate();

                  return ListTile(
                    leading: Icon(
                      type == 'SOS_EMERGENCY' ? Icons.emergency : Icons.call,
                      color: type == 'SOS_EMERGENCY'
                          ? Colors.red
                          : Colors.green,
                    ),
                    title: Text(
                      type == 'SOS_EMERGENCY'
                          ? "Cuộc gọi khẩn cấp SOS"
                          : "Cuộc gọi thường",
                    ),
                    subtitle: Text(
                      time != null
                          ? DateFormat('HH:mm - dd/MM/yyyy').format(time)
                          : 'Đang xử lý...',
                    ),
                    trailing: Text(
                      data['status'] == 'pending' ? "Chưa xem" : "Đã xem",
                      style: TextStyle(
                        color: data['status'] == 'pending'
                            ? Colors.orange
                            : Colors.grey,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

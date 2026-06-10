import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';

class ConnectionController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String currentCarerId = "UID_CON_999"; // Lấy từ Firebase Auth

  @override
  void onInit() {
    super.onInit();
    listenForRequests();
  }

  void listenForRequests() {
    _firestore
        .collection('connection_requests')
        .where('to_carer_id', isEqualTo: currentCarerId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((snapshot) {
          for (var change in snapshot.docChanges) {
            if (change.type == DocumentChangeType.added) {
              final data = change.doc.data() as Map<String, dynamic>;
              _showApprovalDialog(change.doc.id, data);
            }
          }
        });
  }

  void _showApprovalDialog(String requestId, Map<String, dynamic> data) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Yêu cầu kết nối mới"),
        content: Text(
          "${data['from_elder_name']} muốn kết nối với bạn để được hỗ trợ chăm sóc.",
        ),
        actions: [
          TextButton(
            onPressed: () => _handleResponse(requestId, data, false),
            child: const Text("TỪ CHỐI", style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () => _handleResponse(requestId, data, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text("ĐỒNG Ý"),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  void _handleResponse(
    String requestId,
    Map<String, dynamic> data,
    bool isAccepted,
  ) async {
    if (isAccepted) {
      // 1. Cập nhật liên kết chính thức trong bảng users
      await _firestore.collection('users').doc(data['from_elder_id']).update({
        'parentOf': currentCarerId,
      });
    }

    // 2. Xóa hoặc cập nhật trạng thái yêu cầu để không hiện lại
    await _firestore.collection('connection_requests').doc(requestId).delete();

    Get.back(); // Đóng Dialog
    if (isAccepted) Get.snackbar("Thành công", "Đã kết nối với người thân.");
  }
}

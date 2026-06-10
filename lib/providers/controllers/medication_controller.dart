import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MedicationController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Biến quan sát (Observable) - Tự động cập nhật UI khi dữ liệu thay đổi
  var logs = <Map<String, dynamic>>[].obs;
  var isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    // Bắt đầu lắng nghe Firebase ngay khi Controller được khởi tạo
    listenToMedicationLogs();
  }

  void listenToMedicationLogs() {
    _firestore
        .collection('medication_logs')
        .where('elder_id', isEqualTo: 'ME_LAN_123') // Sau này thay bằng ID động
        .orderBy('taken_time', descending: true)
        .limit(5)
        .snapshots()
        .listen((snapshot) {
          // Chuyển đổi dữ liệu từ Firebase thành danh sách Map
          logs.value = snapshot.docs.map((doc) {
            final data = doc.data();
            return data;
          }).toList();

          isLoading.value = false;
        });
  }
}

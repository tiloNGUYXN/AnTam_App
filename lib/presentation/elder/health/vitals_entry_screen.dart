import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';

class InputVitalsScreen extends StatefulWidget {
  const InputVitalsScreen({super.key});

  @override
  State<InputVitalsScreen> createState() => _InputVitalsScreenState();
}

class _InputVitalsScreenState extends State<InputVitalsScreen> {
  // Controllers để lấy dữ liệu từ ô nhập
  final TextEditingController _systolicController = TextEditingController();
  final TextEditingController _diastolicController = TextEditingController();
  final TextEditingController _heartRateController = TextEditingController();

  bool _isLoading = false;

  // Hàm xử lý lưu dữ liệu
  Future<void> _saveVitals() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final deviceId = 'AT-${user.uid.substring(0, 6).toUpperCase()}';

    // 1. Kiểm tra xem các cụ đã nhập đủ số chưa
    if (_systolicController.text.isEmpty ||
        _diastolicController.text.isEmpty ||
        _heartRateController.text.isEmpty) {
      Get.snackbar(
        "Thiếu thông tin",
        "Ông/Bà vui lòng điền đầy đủ các con số nhé!",
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 2. Đẩy dữ liệu lên Firebase
      await FirebaseFirestore.instance.collection('health_metrics').add({
        'device_id': deviceId,
        'systolic': int.parse(_systolicController.text),
        'diastolic': int.parse(_diastolicController.text),
        'heart_rate': int.parse(_heartRateController.text),
        'timestamp': FieldValue.serverTimestamp(),
      });

      // 3. Thông báo thành công và thoát màn hình
      if (mounted) {
        Get.back(); // Quay lại Dashboard
        Get.snackbar(
          "Thành công",
          "Đã lưu kết quả đo. Chúc Ông/Bà nhiều sức khỏe!",
          backgroundColor: Colors.green.shade600,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      Get.snackbar(
        "Lỗi",
        "Đã có lỗi xảy ra. Vui lòng thử lại sau.",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _systolicController.dispose();
    _diastolicController.dispose();
    _heartRateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF025082), // Màu Deep Trust Blue
        title: const Text(
          "Ghi Chỉ Số Sức Khỏe",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        toolbarHeight: 80, // Tăng chiều cao AppBar cho dễ bấm nút Back
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF025082)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "Nhập kết quả từ máy đo:",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 1. Nhóm Huyết Áp
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.blue.shade200, width: 2),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.favorite, color: Colors.red, size: 32),
                            SizedBox(width: 10),
                            Text(
                              "HUYẾT ÁP",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _buildGiantInput(
                                "Số Lớn\n(Tâm thu)",
                                _systolicController,
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                "/",
                                style: TextStyle(
                                  fontSize: 40,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _buildGiantInput(
                                "Số Nhỏ\n(Tâm trương)",
                                _diastolicController,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Nhịp Tim
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.orange.shade200,
                        width: 2,
                      ),
                    ),
                    child: _buildGiantInput(
                      "NHỊP TIM\n(Nhịp/phút)",
                      _heartRateController,
                      isHeartRate: true,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // 3. Nút Lưu Lại Khổng Lồ
                  SizedBox(
                    height: 80,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        elevation: 4,
                      ),
                      onPressed: _saveVitals,
                      child: const Text(
                        "LƯU LẠI",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  // --- WIDGET HELPER CHO Ô NHẬP LIỆU KHỔNG LỒ ---
  Widget _buildGiantInput(
    String label,
    TextEditingController controller, {
    bool isHeartRate = false,
  }) {
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: isHeartRate ? Colors.orange.shade800 : Colors.blue.shade800,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 3, // Giới hạn 3 chữ số để tránh nhập sai
          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            counterText: "", // Ẩn bộ đếm ký tự
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 20),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Colors.grey, width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: isHeartRate ? Colors.orange : Colors.blue,
                width: 3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

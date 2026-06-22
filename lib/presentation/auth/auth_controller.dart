<<<<<<< HEAD
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ungdung_antam/core/routes/app_routes.dart'; // Đảm bảo đường dẫn này khớp với project của bạn

class AuthController extends GetxController {
  // Trình điều khiển text input
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  // Quản lý trạng thái (State)
  final isPasswordHidden = true.obs;
  final isLoading = false.obs;

  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  Future<void> login() async {
    // 1. Lấy dữ liệu người dùng nhập
    String rawInput = emailController.text.trim();
    String password = passwordController.text.trim();

    if (rawInput.isEmpty || password.isEmpty) {
      Get.snackbar(
        "Lỗi",
        "Vui lòng nhập đầy đủ thông tin!",
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
      return;
    }

    // 2. MẸO XỬ LÝ SỐ ĐIỆN THOẠI THÀNH EMAIL
    String emailToLogin = rawInput;
    // Nếu người dùng nhập chuỗi KHÔNG có dấu @ (tức là họ đang nhập số điện thoại)
    if (!rawInput.contains('@')) {
      // Tự động gắn thêm đuôi ảo để qua mặt Firebase
      emailToLogin = "$rawInput@antam.com";
    }

    try {
      isLoading.value = true;

      // 3. Đăng nhập với Firebase (sử dụng emailToLogin đã được format)
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: emailToLogin, password: password);

      User? user = userCredential.user;

      if (user != null) {
        // ... (Phần logic lấy Role từ Firestore và chuyển trang Get.offAllNamed giữ nguyên như cũ)
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists && userDoc.data() != null) {
          Map<String, dynamic> userData =
              userDoc.data() as Map<String, dynamic>;
          String role = (userData['role'] ?? 'elder')
              .toString()
              .trim()
              .toLowerCase();

          if (kIsWeb && role != 'admin') {
            await FirebaseAuth.instance.signOut();
            Get.snackbar(
              "Không có quyền",
              "Trang web quản trị chỉ dành cho admin.",
              backgroundColor: Colors.orange.shade700,
              colorText: Colors.white,
            );
            return;
          }

          if (!kIsWeb && role == 'admin') {
            await FirebaseAuth.instance.signOut();
            Get.snackbar(
              "Không có quyền",
              "Admin vui lòng đăng nhập bằng cổng web.",
              backgroundColor: Colors.orange.shade700,
              colorText: Colors.white,
            );
            return;
          }

          if (role == 'elder') {
            Get.offAllNamed(Routes.ELDER_MAIN);
          } else if (role == 'carer' || role == 'caregiver') {
            Get.offAllNamed(Routes.CARER_MAIN);
          } else if (role == 'admin') {
            Get.offAllNamed(Routes.ADMIN_DASHBOARD);
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      // Xử lý lỗi
      String message = "Đã xảy ra lỗi đăng nhập. Vui lòng thử lại.";
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        message = "Tài khoản hoặc mật khẩu không chính xác.";
      } else if (e.code == 'wrong-password') {
        message = "Mật khẩu không chính xác.";
      } else if (e.code == 'invalid-email') {
        message = "Định dạng không hợp lệ.";
      }

      Get.snackbar(
        "Đăng nhập thất bại",
        message,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        "Lỗi hệ thống",
        e.toString(),
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    // Dọn dẹp bộ nhớ khi Controller bị hủy
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
=======
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ungdung_antam/core/routes/app_routes.dart'; // Đảm bảo đường dẫn này khớp với project của bạn

class AuthController extends GetxController {
  // Trình điều khiển text input
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  // Quản lý trạng thái (State)
  final isPasswordHidden = true.obs;
  final isLoading = false.obs;

  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  Future<void> login() async {
    // 1. Lấy dữ liệu người dùng nhập
    String rawInput = emailController.text.trim();
    String password = passwordController.text.trim();

    if (rawInput.isEmpty || password.isEmpty) {
      Get.snackbar(
        "Lỗi",
        "Vui lòng nhập đầy đủ thông tin!",
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
      return;
    }

    // 2. MẸO XỬ LÝ SỐ ĐIỆN THOẠI THÀNH EMAIL
    String emailToLogin = rawInput;
    // Nếu người dùng nhập chuỗi KHÔNG có dấu @ (tức là họ đang nhập số điện thoại)
    if (!rawInput.contains('@')) {
      // Tự động gắn thêm đuôi ảo để qua mặt Firebase
      emailToLogin = "$rawInput@antam.com";
    }

    try {
      isLoading.value = true;

      // 3. Đăng nhập với Firebase (sử dụng emailToLogin đã được format)
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: emailToLogin, password: password);

      User? user = userCredential.user;

      if (user != null) {
        // ... (Phần logic lấy Role từ Firestore và chuyển trang Get.offAllNamed giữ nguyên như cũ)
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists && userDoc.data() != null) {
          Map<String, dynamic> userData =
              userDoc.data() as Map<String, dynamic>;
          String role = (userData['role'] ?? 'elder')
              .toString()
              .trim()
              .toLowerCase();

          if (role == 'elder') {
            Get.offAllNamed(Routes.ELDER_MAIN);
          } else if (role == 'carer' || role == 'caregiver') {
            Get.offAllNamed(Routes.CARER_MAIN);
          } else if (role == 'admin') {
            Get.offAllNamed(Routes.ADMIN_DASHBOARD);
          } else {
            Get.snackbar(
              "Lỗi phân quyền",
              "Vai trò '$role' chưa được hỗ trợ.",
              backgroundColor: Colors.orange.shade700,
              colorText: Colors.white,
            );
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      // Xử lý lỗi
      String message = "Đã xảy ra lỗi đăng nhập. Vui lòng thử lại.";
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        message = "Tài khoản hoặc mật khẩu không chính xác.";
      } else if (e.code == 'wrong-password') {
        message = "Mật khẩu không chính xác.";
      } else if (e.code == 'invalid-email') {
        message = "Định dạng không hợp lệ.";
      }

      Get.snackbar(
        "Đăng nhập thất bại",
        message,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        "Lỗi hệ thống",
        e.toString(),
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    // Dọn dẹp bộ nhớ khi Controller bị hủy
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e

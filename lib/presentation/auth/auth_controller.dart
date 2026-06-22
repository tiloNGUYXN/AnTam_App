import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ungdung_antam/core/routes/app_routes.dart';

class AuthController extends GetxController {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final isPasswordHidden = true.obs;
  final isLoading = false.obs;

  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  Future<void> login() async {
    final rawInput = emailController.text.trim();
    final password = passwordController.text.trim();

    if (rawInput.isEmpty || password.isEmpty) {
      Get.snackbar(
        'Lỗi',
        'Vui lòng nhập đầy đủ thông tin!',
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
      return;
    }

    final emailToLogin = rawInput.contains('@')
        ? rawInput
        : '$rawInput@antam.com';

    try {
      isLoading.value = true;
      final userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: emailToLogin, password: password);
      final user = userCredential.user;
      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!userDoc.exists || userDoc.data() == null) return;

      final userData = userDoc.data() as Map<String, dynamic>;
      final role = (userData['role'] ?? 'elder')
          .toString()
          .trim()
          .toLowerCase();

      if (kIsWeb && role != 'admin') {
        await FirebaseAuth.instance.signOut();
        Get.snackbar(
          'Không có quyền',
          'Trang web quản trị chỉ dành cho admin.',
          backgroundColor: Colors.orange.shade700,
          colorText: Colors.white,
        );
        return;
      }

      if (!kIsWeb && role == 'admin') {
        await FirebaseAuth.instance.signOut();
        Get.snackbar(
          'Không có quyền',
          'Admin vui lòng đăng nhập bằng cổng web.',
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
    } on FirebaseAuthException catch (e) {
      var message = 'Đã xảy ra lỗi đăng nhập. Vui lòng thử lại.';
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        message = 'Tài khoản hoặc mật khẩu không chính xác.';
      } else if (e.code == 'wrong-password') {
        message = 'Mật khẩu không chính xác.';
      } else if (e.code == 'invalid-email') {
        message = 'Định dạng không hợp lệ.';
      }

      Get.snackbar(
        'Đăng nhập thất bại',
        message,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Lỗi hệ thống',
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
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}

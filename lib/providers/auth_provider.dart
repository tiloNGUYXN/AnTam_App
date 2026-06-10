import 'package:flutter/material.dart';
import 'package:ungdung_antam/core/services/auth_service.dart';
import 'package:ungdung_antam/core/services/notification_service.dart';

class AntamAuthProvider extends ChangeNotifier {
  AntamAuthProvider({
    AuthService? authService,
    NotificationService? notificationService,
  }) : _authService = authService ?? AuthService(),
       _notificationService = notificationService ?? NotificationService();

  final AuthService _authService;
  final NotificationService _notificationService;

  bool loading = false;
  String? error;

  Future<void> signIn(String email, String password) async {
    await _guard(() async {
      await _authService.signIn(email: email, password: password);
      final uid = _authService.currentUser?.uid;
      if (uid != null) await _notificationService.initForUser(uid);
    });
  }

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    await _guard(() async {
      final user = await _authService.register(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
        phone: phone,
      );
      await _notificationService.initForUser(user.id);
    });
  }

  Future<void> resetPassword(String email) async {
    await _guard(() => _authService.resetPassword(email));
  }

  Future<void> signOut() async {
    await _guard(_authService.signOut);
  }

  Future<void> _guard(Future<void> Function() task) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await task();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

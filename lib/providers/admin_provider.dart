import 'package:flutter/material.dart';
import 'package:ungdung_antam/data/repositories/antam_repository.dart';

class AdminProvider extends ChangeNotifier {
  AdminProvider({AntamRepository? repository})
    : _repository = repository ?? AntamRepository();

  final AntamRepository _repository;

  bool loading = false;
  String? error;
  AdminStats? stats;

  Future<void> loadStats() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      stats = await _repository.fetchAdminStats();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

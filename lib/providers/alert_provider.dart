import 'package:flutter/material.dart';
import 'package:ungdung_antam/data/repositories/antam_repository.dart';

class AlertProvider extends ChangeNotifier {
  AlertProvider({AntamRepository? repository})
    : _repository = repository ?? AntamRepository();

  final AntamRepository _repository;

  String? levelFilter;
  bool loading = false;
  String? error;

  void setLevelFilter(String? level) {
    levelFilter = level;
    notifyListeners();
  }

  Future<void> markRead(String alertId) async {
    await _guard(() => _repository.markAlertRead(alertId));
  }

  Future<void> resolve(String alertId) async {
    await _guard(() => _repository.resolveAlert(alertId));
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

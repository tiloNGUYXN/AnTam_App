import 'package:flutter/material.dart';
import 'package:ungdung_antam/data/models/app_user.dart';
import 'package:ungdung_antam/data/models/health_record.dart';
import 'package:ungdung_antam/data/repositories/antam_repository.dart';

class HealthProvider extends ChangeNotifier {
  HealthProvider({AntamRepository? repository})
    : _repository = repository ?? AntamRepository();

  final AntamRepository _repository;

  bool loading = false;
  String? error;

  Future<void> addRecord(HealthRecord record) async {
    await _guard(() => _repository.addHealthRecord(record));
  }

  Future<void> simulateDevice(AppUser elder, String familyId) async {
    await _guard(
      () => _repository.simulateDeviceRecord(elder: elder, familyId: familyId),
    );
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

import 'package:flutter/material.dart';
import 'package:ungdung_antam/data/models/app_user.dart';
import 'package:ungdung_antam/data/repositories/antam_repository.dart';

class FamilyProvider extends ChangeNotifier {
  FamilyProvider({AntamRepository? repository})
    : _repository = repository ?? AntamRepository();

  final AntamRepository _repository;

  bool loading = false;
  String? error;
  String? pairingCode;

  Future<void> createPairingCode(AppUser elder) async {
    await _guard(() async {
      pairingCode = await _repository.createFamilyPairing(elder);
    });
  }

  Future<void> linkCaregiver(String caregiverId, String code) async {
    await _guard(() async {
      await _repository.linkCaregiverWithCode(
        caregiverId: caregiverId,
        pairingCode: code,
      );
    });
  }

  Future<void> seedDemo(AppUser user) async {
    await _guard(() => _repository.seedDemoData(user));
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

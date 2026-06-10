import 'package:flutter/material.dart';
import 'package:ungdung_antam/data/models/app_user.dart';
import 'package:ungdung_antam/data/models/medication_model.dart';
import 'package:ungdung_antam/data/repositories/antam_repository.dart';

class MedicationProvider extends ChangeNotifier {
  MedicationProvider({AntamRepository? repository})
    : _repository = repository ?? AntamRepository();

  final AntamRepository _repository;

  bool loading = false;
  String? error;

  Future<void> saveMedication(MedicationModel medication) async {
    await _guard(() => _repository.saveMedication(medication));
  }

  Future<void> confirmTaken(MedicationModel medication, String time) async {
    await _guard(
      () => _repository.confirmMedicationTaken(
        medication: medication,
        scheduledTime: time,
      ),
    );
  }

  Future<void> checkMissed(AppUser elder, String familyId) async {
    await _guard(
      () =>
          _repository.checkMissedMedications(elder: elder, familyId: familyId),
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

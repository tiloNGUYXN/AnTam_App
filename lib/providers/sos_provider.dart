import 'package:flutter/material.dart';
import 'package:ungdung_antam/core/services/location_service.dart';
import 'package:ungdung_antam/data/models/app_user.dart';
import 'package:ungdung_antam/data/repositories/antam_repository.dart';

class SosProvider extends ChangeNotifier {
  SosProvider({AntamRepository? repository, LocationService? locationService})
    : _repository = repository ?? AntamRepository(),
      _locationService = locationService ?? LocationService();

  final AntamRepository _repository;
  final LocationService _locationService;

  bool loading = false;
  String? error;
  String? status;

  Future<void> triggerSos({
    required AppUser elder,
    required String familyId,
    String type = 'manual_sos',
  }) async {
    await _guard(() async {
      final position = await _locationService.currentPosition();
      await _repository.createSos(
        elder: elder,
        familyId: familyId,
        type: type,
        position: position,
      );
      status = 'Da gui SOS, dang cho nguoi cham soc xu ly';
    });
  }

  Future<void> triggerSosWithoutGps({
    required AppUser elder,
    required String familyId,
    required String type,
  }) async {
    await _guard(() async {
      await _repository.createSos(elder: elder, familyId: familyId, type: type);
      status = 'Da gui SOS khong kem GPS';
    });
  }

  Future<void> checkSafeZone({
    required AppUser elder,
    required String familyId,
  }) async {
    await _guard(() async {
      final position = await _locationService.currentPosition();
      await _repository.checkSafeZone(
        elder: elder,
        familyId: familyId,
        position: position,
      );
      status = 'Da cap nhat vi tri';
    });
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

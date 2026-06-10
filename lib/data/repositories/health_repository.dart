import 'package:ungdung_antam/data/models/health_record.dart';
import 'package:ungdung_antam/data/repositories/antam_repository.dart';

class HealthRepository {
  HealthRepository({AntamRepository? repository})
    : _repository = repository ?? AntamRepository();

  final AntamRepository _repository;

  Future<void> saveRecord(HealthRecord record) {
    return _repository.addHealthRecord(record);
  }

  Future<void> syncPendingRecords() async {
    // Ban moi dung Firestore realtime, khong con hang doi offline tuy bien.
  }
}

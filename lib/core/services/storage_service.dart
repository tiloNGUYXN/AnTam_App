import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:ungdung_antam/core/services/firebase_service.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseService.storage;

  Future<String> uploadFamilyPhoto({
    required String familyId,
    required File file,
  }) async {
    final ref = _storage.ref('families/$familyId/family_photo.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }
}

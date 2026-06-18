import 'dart:io';
import 'dart:typed_data';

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

  Future<String> uploadHealthRecordAttachment({
    required String elderId,
    required String recordId,
    required String fileName,
    required String contentType,
    File? file,
    Uint8List? bytes,
  }) async {
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final ref = _storage.ref(
      'health_records/$elderId/$recordId/${DateTime.now().millisecondsSinceEpoch}_$safeName',
    );
    final metadata = SettableMetadata(contentType: contentType);

    if (bytes != null) {
      await ref.putData(bytes, metadata);
    } else if (file != null) {
      await ref.putFile(file, metadata);
    } else {
      throw ArgumentError('Can co file hoac bytes de upload');
    }

    return ref.getDownloadURL();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class FamilyModel {
  const FamilyModel({
    required this.id,
    required this.elderId,
    required this.caregiverIds,
    required this.pairingCode,
    this.name,
    this.familyPhotoUrl,
    this.createdAt,
  });

  final String id;
  final String elderId;
  final List<String> caregiverIds;
  final String pairingCode;
  final String? name;
  final String? familyPhotoUrl;
  final DateTime? createdAt;

  factory FamilyModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return FamilyModel(
      id: doc.id,
      elderId: data['elderId'] as String? ?? '',
      caregiverIds: List<String>.from(data['caregiverIds'] as List? ?? []),
      pairingCode: data['pairingCode'] as String? ?? '',
      name: data['name'] as String?,
      familyPhotoUrl: data['familyPhotoUrl'] as String?,
      createdAt: _readDate(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'elderId': elderId,
      'caregiverIds': caregiverIds,
      'pairingCode': pairingCode,
      'name': name,
      'familyPhotoUrl': familyPhotoUrl,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

DateTime? _readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

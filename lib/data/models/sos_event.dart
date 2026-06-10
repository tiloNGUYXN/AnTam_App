import 'package:cloud_firestore/cloud_firestore.dart';

class SosEvent {
  const SosEvent({
    required this.id,
    required this.familyId,
    required this.elderId,
    required this.type,
    required this.status,
    this.latitude,
    this.longitude,
    this.createdAt,
  });

  final String id;
  final String familyId;
  final String elderId;
  final String type;
  final String status;
  final double? latitude;
  final double? longitude;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() {
    return {
      'familyId': familyId,
      'elderId': elderId,
      'type': type,
      'status': status,
      'latitude': latitude,
      'longitude': longitude,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class MedicationModel {
  const MedicationModel({
    required this.id,
    required this.familyId,
    required this.elderId,
    required this.name,
    required this.dosage,
    required this.times,
    required this.active,
    this.notes,
    this.createdBy,
  });

  final String id;
  final String familyId;
  final String elderId;
  final String name;
  final String dosage;
  final List<String> times;
  final bool active;
  final String? notes;
  final String? createdBy;

  factory MedicationModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return MedicationModel(
      id: doc.id,
      familyId: data['familyId'] as String? ?? '',
      elderId: data['elderId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      dosage: data['dosage'] as String? ?? '',
      times: List<String>.from(data['times'] as List? ?? []),
      active: data['active'] as bool? ?? true,
      notes: data['notes'] as String?,
      createdBy: data['createdBy'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'familyId': familyId,
      'elderId': elderId,
      'name': name,
      'dosage': dosage,
      'times': times,
      'active': active,
      'notes': notes,
      'createdBy': createdBy,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class MedicationLog {
  const MedicationLog({
    required this.id,
    required this.medicationId,
    required this.elderId,
    required this.familyId,
    required this.dateKey,
    required this.scheduledTime,
    required this.status,
    this.takenAt,
  });

  final String id;
  final String medicationId;
  final String elderId;
  final String familyId;
  final String dateKey;
  final String scheduledTime;
  final String status;
  final DateTime? takenAt;

  Map<String, dynamic> toMap() {
    return {
      'medicationId': medicationId,
      'elderId': elderId,
      'familyId': familyId,
      'dateKey': dateKey,
      'scheduledTime': scheduledTime,
      'status': status,
      'takenAt': takenAt == null ? null : Timestamp.fromDate(takenAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

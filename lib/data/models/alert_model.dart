import 'package:cloud_firestore/cloud_firestore.dart';

class AlertModel {
  const AlertModel({
    required this.id,
    required this.familyId,
    required this.elderId,
    required this.type,
    required this.level,
    required this.title,
    required this.message,
    required this.status,
    required this.isRead,
    this.latitude,
    this.longitude,
    this.createdAt,
    this.resolvedAt,
  });

  final String id;
  final String familyId;
  final String elderId;
  final String type;
  final String level;
  final String title;
  final String message;
  final String status;
  final bool isRead;
  final double? latitude;
  final double? longitude;
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  factory AlertModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AlertModel(
      id: doc.id,
      familyId: data['familyId'] as String? ?? '',
      elderId: data['elderId'] as String? ?? '',
      type: data['type'] as String? ?? '',
      level: data['level'] as String? ?? 'warning',
      title: data['title'] as String? ?? 'Canh bao',
      message: data['message'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      isRead: data['isRead'] as bool? ?? false,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      createdAt: _readDate(data['createdAt']),
      resolvedAt: _readDate(data['resolvedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'familyId': familyId,
      'elderId': elderId,
      'type': type,
      'level': level,
      'title': title,
      'message': message,
      'status': status,
      'isRead': isRead,
      'latitude': latitude,
      'longitude': longitude,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'resolvedAt': resolvedAt == null ? null : Timestamp.fromDate(resolvedAt!),
    };
  }
}

DateTime? _readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

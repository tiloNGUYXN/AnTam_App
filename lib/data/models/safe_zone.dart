import 'package:cloud_firestore/cloud_firestore.dart';

class SafeZone {
  const SafeZone({
    required this.id,
    required this.familyId,
    required this.elderId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.active,
  });

  final String id;
  final String familyId;
  final String elderId;
  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;
  final bool active;

  factory SafeZone.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return SafeZone(
      id: doc.id,
      familyId: data['familyId'] as String? ?? '',
      elderId: data['elderId'] as String? ?? '',
      name: data['name'] as String? ?? 'Vung an toan',
      latitude: (data['latitude'] as num? ?? 0).toDouble(),
      longitude: (data['longitude'] as num? ?? 0).toDouble(),
      radiusMeters: (data['radiusMeters'] as num? ?? 300).toDouble(),
      active: data['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'familyId': familyId,
      'elderId': elderId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'radiusMeters': radiusMeters,
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

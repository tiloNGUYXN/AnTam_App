import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ungdung_antam/core/constants/app_constants.dart';

class HealthRecord {
  const HealthRecord({
    this.id = '',
    this.elderId = '',
    this.familyId = '',
    required this.systolic,
    required this.diastolic,
    required this.heartRate,
    required this.spo2,
    required this.bloodSugar,
    this.weight = 0,
    this.source = 'manual',
    this.riskLevel = AppConstants.levelNormal,
    this.riskScore = 0,
    this.alertMessage = '',
    this.notes,
    this.createdBy,
    this.createdAt,
  });

  final String id;
  final String elderId;
  final String familyId;
  final int systolic;
  final int diastolic;
  final int heartRate;
  final int spo2;
  final double bloodSugar;
  final double weight;
  final String source;
  final String riskLevel;
  final int riskScore;
  final String alertMessage;
  final String? notes;
  final String? createdBy;
  final DateTime? createdAt;

  factory HealthRecord.empty({
    required String elderId,
    required String familyId,
    String? createdBy,
  }) {
    return HealthRecord(
      id: '',
      elderId: elderId,
      familyId: familyId,
      systolic: 120,
      diastolic: 80,
      heartRate: 78,
      spo2: 98,
      bloodSugar: 5.6,
      weight: 58,
      source: 'manual',
      riskLevel: AppConstants.levelNormal,
      createdBy: createdBy,
    );
  }

  factory HealthRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return HealthRecord(
      id: doc.id,
      elderId: data['elderId'] as String? ?? '',
      familyId: data['familyId'] as String? ?? '',
      systolic: (data['systolic'] as num? ?? 0).toInt(),
      diastolic: (data['diastolic'] as num? ?? 0).toInt(),
      heartRate: (data['heartRate'] as num? ?? 0).toInt(),
      spo2: (data['spo2'] as num? ?? 0).toInt(),
      bloodSugar: (data['bloodSugar'] as num? ?? 0).toDouble(),
      weight: (data['weight'] as num? ?? 0).toDouble(),
      source: data['source'] as String? ?? 'manual',
      riskLevel: data['riskLevel'] as String? ?? AppConstants.levelNormal,
      riskScore: (data['riskScore'] as num? ?? 0).toInt(),
      alertMessage: data['alertMessage'] as String? ?? '',
      notes: data['notes'] as String?,
      createdBy: data['createdBy'] as String?,
      createdAt: _readDate(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap({bool useServerTime = true}) {
    return {
      'elderId': elderId,
      'familyId': familyId,
      'systolic': systolic,
      'diastolic': diastolic,
      'heartRate': heartRate,
      'spo2': spo2,
      'bloodSugar': bloodSugar,
      'weight': weight,
      'source': source,
      'riskLevel': riskLevel,
      'riskScore': riskScore,
      'alertMessage': alertMessage,
      'notes': notes,
      'createdBy': createdBy,
      'createdAt': useServerTime || createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }

  HealthRecord copyWith({
    String? id,
    int? systolic,
    int? diastolic,
    int? heartRate,
    int? spo2,
    double? bloodSugar,
    double? weight,
    String? source,
    String? riskLevel,
    int? riskScore,
    String? alertMessage,
    String? notes,
    DateTime? createdAt,
  }) {
    return HealthRecord(
      id: id ?? this.id,
      elderId: elderId,
      familyId: familyId,
      systolic: systolic ?? this.systolic,
      diastolic: diastolic ?? this.diastolic,
      heartRate: heartRate ?? this.heartRate,
      spo2: spo2 ?? this.spo2,
      bloodSugar: bloodSugar ?? this.bloodSugar,
      weight: weight ?? this.weight,
      source: source ?? this.source,
      riskLevel: riskLevel ?? this.riskLevel,
      riskScore: riskScore ?? this.riskScore,
      alertMessage: alertMessage ?? this.alertMessage,
      notes: notes ?? this.notes,
      createdBy: createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

DateTime? _readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

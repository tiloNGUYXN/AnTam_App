import 'package:ungdung_antam/core/constants/app_constants.dart';
import 'package:ungdung_antam/data/models/health_record.dart';

class RiskAssessment {
  const RiskAssessment({
    required this.riskLevel,
    required this.riskScore,
    required this.alertMessage,
    required this.reasons,
  });

  final String riskLevel;
  final int riskScore;
  final String alertMessage;
  final List<String> reasons;

  // Getter cu de cac repository hien tai khong bi vo.
  String get level => riskLevel;

  bool get shouldCreateAlert =>
      riskLevel == AppConstants.levelDanger ||
      riskLevel == AppConstants.levelEmergency;
}

class RiskEngine {
  RiskEngine._();

  static RiskAssessment evaluate(HealthRecord record) {
    var riskLevel = AppConstants.levelNormal;
    final reasons = <String>[];

    // Uu tien muc nguy co cao nhat khi co nhieu dau hieu bat thuong.
    if (record.systolic >= 180 || record.diastolic >= 120) {
      riskLevel = AppConstants.levelEmergency;
      reasons.add('Huyet ap >= 180/120 mmHg');
    } else if (record.systolic >= 140 || record.diastolic >= 90) {
      riskLevel = _maxLevel(riskLevel, AppConstants.levelWarning);
      reasons.add('Huyet ap >= 140/90 mmHg');
    }

    if (record.spo2 < 92) {
      riskLevel = _maxLevel(riskLevel, AppConstants.levelDanger);
      reasons.add('SpO2 < 92%');
    }

    if (record.heartRate > 130 || record.heartRate < 50) {
      riskLevel = _maxLevel(riskLevel, AppConstants.levelDanger);
      reasons.add('Nhip tim bat thuong');
    }

    return RiskAssessment(
      riskLevel: riskLevel,
      riskScore: _scoreForLevel(riskLevel),
      alertMessage: _messageFor(riskLevel, reasons),
      reasons: reasons,
    );
  }

  static String _maxLevel(String current, String next) {
    const priority = {
      AppConstants.levelNormal: 0,
      AppConstants.levelWarning: 1,
      AppConstants.levelDanger: 2,
      AppConstants.levelEmergency: 3,
    };
    return (priority[next] ?? 0) > (priority[current] ?? 0) ? next : current;
  }

  static int _scoreForLevel(String level) {
    return switch (level) {
      AppConstants.levelEmergency => 100,
      AppConstants.levelDanger => 80,
      AppConstants.levelWarning => 50,
      _ => 0,
    };
  }

  static String _messageFor(String level, List<String> reasons) {
    if (level == AppConstants.levelNormal) {
      return 'Chi so hien tai trong nguong binh thuong.';
    }

    final prefix = switch (level) {
      AppConstants.levelEmergency => 'Khan cap',
      AppConstants.levelDanger => 'Nguy hiem',
      AppConstants.levelWarning => 'Canh bao',
      _ => 'Thong tin',
    };

    return '$prefix: ${reasons.join(', ')}.';
  }
}

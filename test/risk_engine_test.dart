import 'package:flutter_test/flutter_test.dart';
import 'package:ungdung_antam/core/constants/app_constants.dart';
import 'package:ungdung_antam/core/utils/risk_engine.dart';
import 'package:ungdung_antam/data/models/health_record.dart';

void main() {
  group('RiskEngine', () {
    test('tra ve normal khi cac chi so binh thuong', () {
      final result = RiskEngine.evaluate(_record());

      expect(result.riskLevel, AppConstants.levelNormal);
      expect(result.riskScore, 0);
      expect(result.alertMessage, contains('binh thuong'));
    });

    test('huyet ap >= 140/90 la warning', () {
      final result = RiskEngine.evaluate(_record(systolic: 145));

      expect(result.riskLevel, AppConstants.levelWarning);
      expect(result.riskScore, 50);
      expect(result.alertMessage, contains('Huyet ap'));
    });

    test('huyet ap >= 180/120 la emergency', () {
      final result = RiskEngine.evaluate(_record(diastolic: 120));

      expect(result.riskLevel, AppConstants.levelEmergency);
      expect(result.riskScore, 100);
      expect(result.shouldCreateAlert, isTrue);
    });

    test('SpO2 < 92 la danger', () {
      final result = RiskEngine.evaluate(_record(spo2: 91));

      expect(result.riskLevel, AppConstants.levelDanger);
      expect(result.riskScore, 80);
      expect(result.alertMessage, contains('SpO2'));
    });

    test('nhip tim > 130 hoac < 50 la danger', () {
      final highHr = RiskEngine.evaluate(_record(heartRate: 131));
      final lowHr = RiskEngine.evaluate(_record(heartRate: 49));

      expect(highHr.riskLevel, AppConstants.levelDanger);
      expect(lowHr.riskLevel, AppConstants.levelDanger);
    });
  });
}

HealthRecord _record({
  int systolic = 120,
  int diastolic = 80,
  int heartRate = 75,
  int spo2 = 98,
  double bloodSugar = 5.6,
}) {
  return HealthRecord(
    systolic: systolic,
    diastolic: diastolic,
    heartRate: heartRate,
    spo2: spo2,
    bloodSugar: bloodSugar,
  );
}

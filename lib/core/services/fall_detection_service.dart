import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

class FallDetectionService {
  StreamSubscription<AccelerometerEvent>? _accelerometerSub;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSub;
  Timer? _stillTimer;
  double _lastMagnitude = 9.8;
  double _gyroMagnitude = 0;
  bool _candidate = false;

  void start({required void Function() onFallCandidate}) {
    stop();
    _accelerometerSub =
        accelerometerEventStream(
          samplingPeriod: SensorInterval.normalInterval,
        ).listen((event) {
          final magnitude = sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          final delta = (magnitude - _lastMagnitude).abs();
          _lastMagnitude = magnitude;

          // Roi nga thuong co va cham manh, sau do may nam yen.
          if (!_candidate && delta > 18) {
            _candidate = true;
            _stillTimer?.cancel();
            _stillTimer = Timer(const Duration(seconds: 30), () {
              if (_candidate && _gyroMagnitude < 0.8) {
                onFallCandidate();
              }
              _candidate = false;
            });
          }

          if (_candidate && (delta > 4 || _gyroMagnitude > 2.5)) {
            _candidate = false;
            _stillTimer?.cancel();
          }
        });

    _gyroscopeSub =
        gyroscopeEventStream(
          samplingPeriod: SensorInterval.normalInterval,
        ).listen((event) {
          _gyroMagnitude = sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
        });
  }

  void stop() {
    _accelerometerSub?.cancel();
    _gyroscopeSub?.cancel();
    _stillTimer?.cancel();
    _candidate = false;
  }
}

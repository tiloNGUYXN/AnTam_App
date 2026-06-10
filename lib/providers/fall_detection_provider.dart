import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ungdung_antam/core/services/fall_detection_service.dart';

class FallDetectionProvider extends ChangeNotifier {
  FallDetectionProvider({FallDetectionService? service})
    : _service = service ?? FallDetectionService();

  final FallDetectionService _service;

  bool enabled = false;
  bool dialogVisible = false;
  int remainingSeconds = 15;
  Timer? _countdown;
  Future<void> Function()? _onTimeout;

  void start({required Future<void> Function() onTimeout}) {
    _onTimeout = onTimeout;
    enabled = true;
    _service.start(onFallCandidate: _showDialog);
    notifyListeners();
  }

  void stop() {
    enabled = false;
    dialogVisible = false;
    _countdown?.cancel();
    _service.stop();
    notifyListeners();
  }

  void markOk() {
    dialogVisible = false;
    _countdown?.cancel();
    notifyListeners();
  }

  void _showDialog() {
    dialogVisible = true;
    remainingSeconds = 15;
    _countdown?.cancel();
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) async {
      remainingSeconds--;
      notifyListeners();
      if (remainingSeconds <= 0) {
        timer.cancel();
        dialogVisible = false;
        notifyListeners();
        await _onTimeout?.call();
      }
    });
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}

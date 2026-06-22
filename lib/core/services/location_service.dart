import 'package:geolocator/geolocator.dart';

class LocationService {
  static const double defaultPoorAccuracyMeters = 100;

  Future<Position> currentPosition() async {
    final position = await tryCurrentPosition();
    if (position == null) {
      throw Exception('Chua cap quyen vi tri hoac dich vu vi tri dang tat');
    }
    return position;
  }

  Future<Position?> tryCurrentPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilter = 10,
    Duration timeLimit = const Duration(seconds: 12),
  }) async {
    final ready = await ensureLocationReady();
    if (!ready) {
      return null;
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          distanceFilter: distanceFilter,
          timeLimit: timeLimit,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<Position?> tryBestCurrentPosition({
    int samples = 3,
    double desiredAccuracyMeters = 30,
    Duration timeLimitPerSample = const Duration(seconds: 10),
  }) async {
    final ready = await ensureLocationReady();
    if (!ready) return null;

    Position? best;
    for (var i = 0; i < samples; i++) {
      final position = await tryCurrentPosition(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        timeLimit: timeLimitPerSample,
      );
      if (position == null) continue;
      if (best == null || position.accuracy < best.accuracy) {
        best = position;
      }
      if (position.accuracy <= desiredAccuracyMeters) {
        break;
      }
    }

    best ??= await Geolocator.getLastKnownPosition();
    return best;
  }

  Future<bool> ensureLocationReady() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return false;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission != LocationPermission.denied &&
        permission != LocationPermission.deniedForever;
  }
}

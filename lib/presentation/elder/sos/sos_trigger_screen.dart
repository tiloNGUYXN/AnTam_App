import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ungdung_antam/core/services/firebase_data_service.dart';

// Import màn hình Thành công toàn cảnh
import 'sos_alert_sent_screen.dart';

class SOSScreen extends StatefulWidget {
  const SOSScreen({super.key});

  @override
  State<SOSScreen> createState() => _SOSScreenState();
}

class _SOSScreenState extends State<SOSScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  bool _isActivated = false;
  int _countdown = 5;
  Timer? _timer;
  Timer? _liveLocationStopTimer;
  StreamSubscription<Position>? _liveLocationSubscription;
  Position? _currentPosition;

  // --- BẢNG MÀU CHUẨN ---
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryContainer = Color(0xFF8E2900);
  static const Color kTertiaryFixedDim = Color(0xFFFFB59E);
  static const Color kOnTertiaryFixedVariant = Color(0xFF842500);
  static const Color kErrorContainer = Color(0xFFFFDAD6);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kOnSurface = Color(0xFF191C1E);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _timer?.cancel();
    _liveLocationStopTimer?.cancel();
    _liveLocationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _triggerSOS() async {
    if (_isActivated) return;

    setState(() {
      _isActivated = true;
      _countdown = 5;
    });

    _fetchLocation();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        timer.cancel();
        _sendEmergencyAlert();
      }
    });
  }

  void _cancelSOS() {
    _timer?.cancel();
    setState(() {
      _isActivated = false;
      _countdown = 5;
    });
  }

  Future<void> _fetchLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        _currentPosition = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 5,
          ),
        );
        if (mounted) setState(() {});
      }
    } catch (e) {
      debugPrint("Lỗi GPS: $e");
    }
  }

  // GỬI LÊN FIREBASE VÀ CHUYỂN SANG MÀN HÌNH THÀNH CÔNG
  Future<void> _sendEmergencyAlert() async {
    try {
      if (_currentPosition == null) {
        await _fetchLocation();
      }

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Chưa đăng nhập');
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final userData = userDoc.data() ?? {};
      final elderName = (userData['name'] ?? 'Ông/Bà').toString();
      final generatedDeviceId = 'AT-${user.uid.substring(0, 6).toUpperCase()}';
      final savedDeviceId = (userData['device_id'] ?? '').toString();
      final canonicalDeviceId = savedDeviceId.isNotEmpty
          ? savedDeviceId
          : generatedDeviceId;
      final alertDeviceIds = <String>{user.uid, canonicalDeviceId};
      final caregiverIds = _extractCaregiverIds(userData);

      DatabaseReference ref = FirebaseDatabase.instance.ref(
        "sos_alerts/${user.uid}",
      );
      String locStr = _currentPosition != null
          ? "${_currentPosition!.latitude}, ${_currentPosition!.longitude}"
          : "Chưa xác định";

      final sosEventRef = await FirebaseFirestore.instance
          .collection('sos_events')
          .add({
            'elder_uid': user.uid,
            'device_id': canonicalDeviceId,
            'elder_name': elderName,
            'caregiver_uids': caregiverIds.toList(),
            'type': 'manual_sos',
            'status': 'pending',
            'latitude': _currentPosition?.latitude,
            'longitude': _currentPosition?.longitude,
            'location': locStr,
            'accuracy_meters': _currentPosition?.accuracy,
            'is_live': _currentPosition != null,
            'created_at': FieldValue.serverTimestamp(),
            'updated_at': FieldValue.serverTimestamp(),
          });

      await ref.set({
        "is_emergency": true,
        "sos_event_id": sosEventRef.id,
        "elder_uid": user.uid,
        "elder_name": elderName,
        "device_id": canonicalDeviceId,
        "location": locStr,
        "latitude": _currentPosition?.latitude,
        "longitude": _currentPosition?.longitude,
        "accuracy_meters": _currentPosition?.accuracy,
        "timestamp": ServerValue.timestamp,
        "address": "Đang cập nhật...",
      });

      await _updateLiveSosLocation(
        elderUid: user.uid,
        deviceId: canonicalDeviceId,
        elderName: elderName,
        sosEventId: sosEventRef.id,
        position: _currentPosition,
      );

      for (final deviceId in alertDeviceIds) {
        await FirebaseProvider().sendSOSAlert(
          elderName,
          deviceId,
          elderUid: user.uid,
          sosEventId: sosEventRef.id,
          latitude: _currentPosition?.latitude,
          longitude: _currentPosition?.longitude,
          accuracyMeters: _currentPosition?.accuracy,
        );
      }

      _startLiveSosLocationTracking(
        elderUid: user.uid,
        deviceId: canonicalDeviceId,
        elderName: elderName,
        sosEventId: sosEventRef.id,
      );

      if (!mounted) return;

      setState(() {
        _isActivated = false;
        _countdown = 5;
      });

      // Mo man hinh thanh cong, giu man SOS ben duoi de nut Da hieu quay lai.
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SOSSuccessScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Lỗi kết nối mạng!")));
      _cancelSOS();
    }
  }

  void _startLiveSosLocationTracking({
    required String elderUid,
    required String deviceId,
    required String elderName,
    required String sosEventId,
  }) {
    _liveLocationSubscription?.cancel();
    _liveLocationStopTimer?.cancel();

    const settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 5,
    );

    _liveLocationSubscription =
        Geolocator.getPositionStream(locationSettings: settings).listen(
          (position) async {
            _currentPosition = position;
            if (mounted) setState(() {});
            await _updateLiveSosLocation(
              elderUid: elderUid,
              deviceId: deviceId,
              elderName: elderName,
              sosEventId: sosEventId,
              position: position,
            );
          },
          onError: (error) {
            debugPrint('Lỗi cập nhật vị trí SOS realtime: $error');
          },
        );

    // Theo doi realtime trong 15 phut sau SOS de tranh ton pin qua lau.
    _liveLocationStopTimer = Timer(const Duration(minutes: 15), () {
      _liveLocationSubscription?.cancel();
      _liveLocationSubscription = null;
      FirebaseFirestore.instance.collection('locations').doc(deviceId).set({
        'is_sos_active': false,
        'sos_stopped_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      FirebaseFirestore.instance.collection('sos_events').doc(sosEventId).set({
        'is_live': false,
        'live_stopped_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> _updateLiveSosLocation({
    required String elderUid,
    required String deviceId,
    required String elderName,
    required String sosEventId,
    required Position? position,
  }) async {
    if (position == null) return;

    final locationText = '${position.latitude}, ${position.longitude}';
    final locationData = <String, dynamic>{
      'device_id': deviceId,
      'elder_uid': elderUid,
      'sos_event_id': sosEventId,
      'elder_name': elderName,
      'latitude': position.latitude,
      'longitude': position.longitude,
      'location': locationText,
      'accuracy_meters': position.accuracy,
      'speed_mps': position.speed,
      'heading': position.heading,
      'is_sos_active': true,
      'updated_at': FieldValue.serverTimestamp(),
      'sos_updated_at': FieldValue.serverTimestamp(),
    };

    await FirebaseFirestore.instance
        .collection('locations')
        .doc(deviceId)
        .set(locationData, SetOptions(merge: true));
    await FirebaseFirestore.instance.collection('locations').doc(elderUid).set({
      ...locationData,
      'linked_device_id': deviceId,
    }, SetOptions(merge: true));

    await FirebaseDatabase.instance.ref("sos_alerts/$elderUid").update({
      "sos_event_id": sosEventId,
      "elder_uid": elderUid,
      "elder_name": elderName,
      "device_id": deviceId,
      "location": locationText,
      "latitude": position.latitude,
      "longitude": position.longitude,
      "accuracy_meters": position.accuracy,
      "is_live": true,
      "updated_at": ServerValue.timestamp,
    });

    await FirebaseFirestore.instance
        .collection('sos_events')
        .doc(sosEventId)
        .set({
          'latitude': position.latitude,
          'longitude': position.longitude,
          'location': locationText,
          'accuracy_meters': position.accuracy,
          'speed_mps': position.speed,
          'heading': position.heading,
          'is_live': true,
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Set<String> _extractCaregiverIds(Map<String, dynamic> userData) {
    final result = <String>{};
    final linkedCarer = userData['linked_carer'];
    if (linkedCarer is String && linkedCarer.trim().isNotEmpty) {
      result.add(linkedCarer.trim());
    }
    final linkedCarers = userData['linked_carers'];
    if (linkedCarers is List) {
      for (final item in linkedCarers) {
        final value = item.toString().trim();
        if (value.isNotEmpty) result.add(value);
      }
    }
    return result;
  }

  Future<void> _callEmergency() async {
    final Uri launchUri = Uri(scheme: 'tel', path: '115');
    if (await canLaunchUrl(launchUri)) await launchUrl(launchUri);
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: _isActivated
            ? Brightness.light
            : Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: _isActivated ? kErrorContainer : kSurface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: _isActivated ? kTertiary : kPrimary,
            size: 28,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Emergency SOS",
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: _isActivated ? kTertiaryContainer : kPrimary,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 40),
                    _buildGiantSOSButton(),
                    const SizedBox(height: 40),
                    if (_isActivated) _buildCancelSection(),
                    const SizedBox(height: 32),
                    _buildLocationCard(),
                  ],
                ),
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Text(
          _isActivated ? "ĐANG BÁO ĐỘNG" : "GỌI CẤP CỨU",
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: _isActivated ? kTertiaryContainer : kPrimary,
            letterSpacing: -0.5,
          ),
        ),
        if (_isActivated) ...[
          const SizedBox(height: 16),
          Text(
            "$_countdown",
            style: const TextStyle(
              fontSize: 100,
              height: 1.0,
              fontWeight: FontWeight.w900,
              color: kTertiaryContainer,
            ),
          ),
          const Text(
            "GIÂY CÒN LẠI",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kOnTertiaryFixedVariant,
              letterSpacing: 2,
            ),
          ),
        ] else ...[
          const SizedBox(height: 16),
          const Text(
            "Chạm vào nút đỏ bên dưới nếu bạn cần sự trợ giúp y tế ngay lập tức.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: kSecondary, height: 1.5),
          ),
        ],
      ],
    );
  }

  Widget _buildGiantSOSButton() {
    return GestureDetector(
      onTap: _triggerSOS,
      child: SizedBox(
        width: 280,
        height: 280,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) => Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: kTertiaryContainer.withValues(
                        alpha: 1 - _animationController.value,
                      ),
                      spreadRadius: _animationController.value * 50,
                      blurRadius: 20,
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [kTertiary, kTertiaryContainer],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: kTertiary.withValues(alpha: 0.5),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 8,
                ),
              ),
              child: const Center(
                child: Text(
                  "SOS",
                  style: TextStyle(
                    fontSize: 80,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCancelSection() {
    return Column(
      children: [
        const Text(
          "Tín hiệu sẽ tự động gửi đi...\nBấm nút bên dưới nếu bạn muốn hủy.",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: kOnTertiaryFixedVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 80,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: kTertiary, width: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: _cancelSOS,
            child: const Text(
              "HỦY BÁO ĐỘNG",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: kTertiary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: kSurfaceContainerLow.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: kTertiaryFixedDim,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: kTertiary,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "VỊ TRÍ HIỆN TẠI",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: kOnTertiaryFixedVariant,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _currentPosition != null
                          ? "Đã xác định tọa độ GPS"
                          : "Đang tìm tín hiệu GPS...",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: kOnSurface,
                      ),
                    ),
                    if (_currentPosition != null)
                      Text(
                        "${_currentPosition!.latitude.toStringAsFixed(4)}, ${_currentPosition!.longitude.toStringAsFixed(4)}",
                        style: const TextStyle(
                          fontSize: 14,
                          color: kSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.4),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: kPrimary, width: 2),
                ),
                child: const CircleAvatar(
                  backgroundImage: NetworkImage(
                    "https://i.pravatar.cc/150?img=47",
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "NGƯỜI GIÁM HỘ",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: kSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Text(
                    "BS. Minh Anh",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: kOnSurface,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(
            height: 56,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              icon: const Icon(Icons.call_rounded),
              label: const Text(
                "GỌI 115",
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
              onPressed: _callEmergency,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ungdung_antam/core/services/firebase_data_service.dart';
import 'package:ungdung_antam/core/services/location_service.dart';

class SafeZoneScreen extends StatefulWidget {
  const SafeZoneScreen({super.key});

  @override
  State<SafeZoneScreen> createState() => _SafeZoneScreenState();
}

class _SafeZoneScreenState extends State<SafeZoneScreen> {
  LatLng _center = const LatLng(10.762622, 106.660172); // Mặc định TP.HCM
  double _radius = 500.0; // Mặc định 500m
  String? _elderDeviceId;
  bool _isLoading = true;
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSurface = Color(0xFFF7F9FB);

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    await _loadLinkedElder();
    if (_elderDeviceId != null) {
      await _loadExistingSafeZone();
    }
    await _getCurrentLocation();
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _loadLinkedElder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (data != null &&
          data['linked_elders'] != null &&
          (data['linked_elders'] as List).isNotEmpty) {
        _elderDeviceId = _normalizeDeviceId(
          data['linked_elders'][0].toString(),
        );
      }
    }
  }

  Future<void> _loadExistingSafeZone() async {
    final doc = await FirebaseFirestore.instance
        .collection('safe_zones')
        .doc(_elderDeviceId)
        .get();
    if (doc.exists) {
      final data = doc.data()!;
      final latitude = (data['latitude'] as num?)?.toDouble();
      final longitude = (data['longitude'] as num?)?.toDouble();
      final radius = (data['radius'] ?? data['radiusMeters']) as num?;
      if (latitude == null || longitude == null || radius == null) return;
      if (!mounted) return;
      setState(() {
        _center = LatLng(latitude, longitude);
        _radius = radius.toDouble();
      });
      _moveMapToCenter();
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await _locationService.tryCurrentPosition();
      if (position == null) {
        debugPrint("Bo qua lay vi tri: chua cap quyen hoac GPS dang tat.");
        return;
      }
      if (!mounted) return;
      setState(() {
        if (_elderDeviceId == null || _center.latitude == 10.762622) {
          _center = LatLng(position.latitude, position.longitude);
          _moveMapToCenter();
        }
      });
    } catch (e) {
      debugPrint("Lỗi lấy vị trí: $e");
    }
  }

  void _saveSafeZone() async {
    if (_elderDeviceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Chưa kết nối thiết bị cha mẹ!")),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseProvider().setSafeZone(
        deviceId: _elderDeviceId!,
        lat: _center.latitude,
        lng: _center.longitude,
        radius: _radius,
        address: "Vùng an toàn đã thiết lập",
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Đã lưu vùng an toàn thành công!")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Thiết lập Vùng An Toàn",
          style: TextStyle(fontWeight: FontWeight.bold, color: kPrimary),
        ),
        backgroundColor: kSurface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: kPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 15,
                    onTap: (tapPosition, point) {
                      setState(() => _center = point);
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.app',
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _center,
                          radius: _radius,
                          useRadiusInMeter: true,
                          color: kPrimary.withValues(alpha: 0.2),
                          borderColor: kPrimary,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _center,
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.location_on,
                            color: Colors.red,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _buildControlPanel(),
                ),
              ],
            ),
    );
  }

  Widget _buildControlPanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Bán kính an toàn",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                "${_radius.toInt()} mét",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          Slider(
            value: _radius,
            min: 100,
            max: 2000,
            divisions: 19,
            activeColor: kPrimary,
            onChanged: (val) => setState(() => _radius = val),
          ),
          const SizedBox(height: 16),
          const Text(
            "Chạm vào bản đồ để chọn tâm vùng an toàn. Nếu người thân đi ra khỏi vòng tròn này, bạn sẽ nhận được cảnh báo.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _saveSafeZone,
              child: const Text(
                "LƯU VÙNG AN TOÀN",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  void _moveMapToCenter() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        _mapController.move(_center, 15);
      } catch (e) {
        debugPrint('Bo qua move map: $e');
      }
    });
  }
}

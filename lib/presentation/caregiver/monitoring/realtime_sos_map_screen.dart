import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart'; // Import thư viện lấy vị trí thực

class SOSMapScreen extends StatefulWidget {
  final double latitude;
  final double longitude;
  final String? elderDeviceId;
  final String elderName;

  const SOSMapScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    this.elderDeviceId,
    this.elderName = 'Ông/Bà',
  });

  @override
  State<SOSMapScreen> createState() => _SOSMapScreenState();
}

class _SOSMapScreenState extends State<SOSMapScreen> {
  late LatLng _elderPosition;
  LatLng? _myRealPosition; // Biến lưu tọa độ thực tế của bạn
  final MapController _mapController = MapController();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _elderLocationSubscription;
  DateTime? _elderLocationUpdatedAt;
  double? _elderAccuracyMeters;
  bool _isSosLive = false;
  bool _centeredLiveLocation = false;
  String? _primaryContactPhone;

  @override
  void initState() {
    super.initState();
    // Tọa độ của ông bà lấy từ Firebase truyền sang
    _elderPosition = LatLng(widget.latitude, widget.longitude);

    // Gọi hàm lấy vị trí thực tế của bạn (Người con) ngay khi mở map
    _getCurrentRealLocation();
    _listenToElderRealtimeLocation();
    _loadPrimaryContactPhone();
  }

  @override
  void dispose() {
    _elderLocationSubscription?.cancel();
    super.dispose();
  }

  void _listenToElderRealtimeLocation() {
    final deviceId = widget.elderDeviceId?.trim();
    if (deviceId == null || deviceId.isEmpty) return;

    _elderLocationSubscription = FirebaseFirestore.instance
        .collection('locations')
        .doc(deviceId)
        .snapshots()
        .listen((snapshot) {
          final data = snapshot.data();
          if (data == null) return;

          final lat = (data['latitude'] as num?)?.toDouble();
          final lng = (data['longitude'] as num?)?.toDouble();
          if (lat == null || lng == null) return;

          final updatedAt = data['sos_updated_at'] ?? data['updated_at'];
          DateTime? updatedDate;
          if (updatedAt is Timestamp) {
            updatedDate = updatedAt.toDate();
          }

          if (!mounted) return;
          setState(() {
            _elderPosition = LatLng(lat, lng);
            _elderAccuracyMeters = (data['accuracy_meters'] as num?)
                ?.toDouble();
            _isSosLive = data['is_sos_active'] as bool? ?? false;
            _elderLocationUpdatedAt = updatedDate;
          });

          if (!_centeredLiveLocation) {
            _centeredLiveLocation = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              try {
                _mapController.move(_elderPosition, 17);
              } catch (_) {}
            });
          }
        });
  }

  Future<void> _loadPrimaryContactPhone() async {
    final deviceId = widget.elderDeviceId?.trim();
    if (deviceId == null || deviceId.isEmpty) return;

    final contacts = await FirebaseFirestore.instance
        .collection('emergency_contacts')
        .where('device_id', isEqualTo: deviceId)
        .get();
    if (contacts.docs.isEmpty || !mounted) return;

    contacts.docs.sort((a, b) {
      final aPrimary = a.data()['is_primary'] as bool? ?? false;
      final bPrimary = b.data()['is_primary'] as bool? ?? false;
      if (aPrimary != bPrimary) return aPrimary ? -1 : 1;
      return 0;
    });

    final phone = (contacts.docs.first.data()['phone'] ?? '').toString();
    if (phone.isNotEmpty && mounted) {
      setState(() => _primaryContactPhone = phone);
    }
  }

  // --- HÀM LẤY VỊ TRÍ CHÍNH XÁC THỰC TẾ ---
  Future<void> _getCurrentRealLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. Kiểm tra xem GPS trên điện thoại đã bật chưa
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    // 2. Kiểm tra quyền truy cập vị trí
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    if (permission == LocationPermission.deniedForever) return;

    // 3. Lấy vị trí với độ chính xác cao nhất (Best For Navigation)
    Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
      ),
    );

    // 4. Cập nhật lên bản đồ
    if (mounted) {
      setState(() {
        _myRealPosition = LatLng(position.latitude, position.longitude);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Vị trí Khẩn Cấp",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.red.shade700,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // 1. GIAO DIỆN BẢN ĐỒ MIỄN PHÍ
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _elderPosition,
              initialZoom: 16.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.ungdung_antam',
              ),
              if (_elderAccuracyMeters != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _elderPosition,
                      radius: _elderAccuracyMeters!.clamp(10, 200).toDouble(),
                      useRadiusInMeter: true,
                      color: Colors.red.withValues(alpha: 0.12),
                      borderColor: Colors.red.withValues(alpha: 0.35),
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // --- GHIM ĐỎ: VỊ TRÍ ÔNG BÀ ---
                  Marker(
                    point: _elderPosition,
                    width: 80,
                    height: 80,
                    child: Column(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 50,
                        ),
                        Text(
                          _isSosLive ? "LIVE SOS" : "VỊ TRÍ SOS",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                            fontSize: 12,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // --- CHẤM XANH: VỊ TRÍ THỰC TẾ CỦA BẠN ---
                  if (_myRealPosition != null)
                    Marker(
                      point: _myRealPosition!,
                      width: 60,
                      height: 60,
                      child: const Column(
                        children: [
                          Icon(
                            Icons.my_location_rounded,
                            color: Colors.blue,
                            size: 30,
                          ),
                          Text(
                            "BẠN",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                              fontSize: 12,
                              backgroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),

          // --- CÁC NÚT ĐIỀU CHỈNH BẢN ĐỒ ---
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              children: [
                // Nút trỏ về ông bà
                FloatingActionButton(
                  heroTag: "btn_elder",
                  backgroundColor: Colors.white,
                  onPressed: () => _mapController.move(_elderPosition, 17.0),
                  child: Icon(Icons.location_on, color: Colors.red.shade700),
                ),
                const SizedBox(height: 12),
                // Nút trỏ về vị trí thực tế của bạn
                FloatingActionButton(
                  heroTag: "btn_me",
                  backgroundColor: Colors.white,
                  onPressed: () {
                    if (_myRealPosition != null) {
                      _mapController.move(_myRealPosition!, 16.0);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Đang tìm vị trí của bạn... Vui lòng bật GPS!",
                          ),
                        ),
                      );
                    }
                  },
                  child: const Icon(Icons.my_location, color: Colors.blue),
                ),
              ],
            ),
          ),

          // 2. THANH CẢNH BÁO (GIỮ NGUYÊN NHƯ CŨ)
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
                border: Border.all(color: Colors.red.shade700, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_rounded,
                        color: Colors.red.shade700,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          "BÁO ĐỘNG KHẨN CẤP",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _buildLocationStatusText(),
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.call, color: Colors.white),
                      label: const Text(
                        "GỌI ĐIỆN NGAY",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      onPressed: () async {
                        final phoneNumber = _primaryContactPhone ?? '115';
                        await _logSosCall(phoneNumber);
                        final Uri launchUri = Uri(
                          scheme: 'tel',
                          path: phoneNumber,
                        );
                        if (await canLaunchUrl(launchUri)) {
                          await launchUrl(launchUri);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _buildLocationStatusText() {
    final accuracyText = _elderAccuracyMeters == null
        ? ''
        : ' Độ chính xác khoảng ${_elderAccuracyMeters!.toStringAsFixed(0)}m.';
    final updatedText = _elderLocationUpdatedAt == null
        ? ''
        : ' Cập nhật lúc ${_formatTime(_elderLocationUpdatedAt!)}.';
    final liveText = _isSosLive
        ? 'Vị trí đang được cập nhật thời gian thực.'
        : 'Đang hiển thị vị trí SOS gần nhất.';

    return '${widget.elderName} vừa bấm nút SOS. $liveText$accuracyText$updatedText';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  Future<void> _logSosCall(String phoneNumber) async {
    final deviceId = widget.elderDeviceId?.trim();
    if (deviceId == null || deviceId.isEmpty) return;

    await FirebaseFirestore.instance.collection('call_logs').add({
      'device_id': deviceId,
      'phone': phoneNumber,
      'contact_name': widget.elderName,
      'direction': 'outgoing',
      'status': 'attempted',
      'source': 'sos_map',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart'; // Import thư viện lấy vị trí thực

class SOSMapScreen extends StatefulWidget {
  final double latitude;
  final double longitude;

  const SOSMapScreen({
    super.key,
    required this.latitude,
    required this.longitude,
  });

  @override
  State<SOSMapScreen> createState() => _SOSMapScreenState();
}

class _SOSMapScreenState extends State<SOSMapScreen> {
  late LatLng _elderPosition;
  LatLng? _myRealPosition; // Biến lưu tọa độ thực tế của bạn
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    // Tọa độ của ông bà lấy từ Firebase truyền sang
    _elderPosition = LatLng(widget.latitude, widget.longitude);

    // Gọi hàm lấy vị trí thực tế của bạn (Người con) ngay khi mở map
    _getCurrentRealLocation();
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
              MarkerLayer(
                markers: [
                  // --- GHIM ĐỎ: VỊ TRÍ ÔNG BÀ ---
                  Marker(
                    point: _elderPosition,
                    width: 80,
                    height: 80,
                    child: const Column(
                      children: [
                        Icon(Icons.location_on, color: Colors.red, size: 50),
                        Text(
                          "ÔNG BÀ Ở ĐÂY",
                          style: TextStyle(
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
                  onPressed: () => _mapController.move(_elderPosition, 16.0),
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
                  const Text(
                    "Ông/Bà vừa bấm nút SOS. Hãy xem bản đồ để di chuyển đến chỗ ông bà hoặc gọi điện ngay!",
                    style: TextStyle(fontSize: 14, color: Colors.black87),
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
                        const phoneNumber = '0912345678';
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
}

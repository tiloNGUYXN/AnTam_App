import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class CarerSOSAlertScreen extends StatefulWidget {
  // Nhận dữ liệu truyền vào từ Firebase (Tọa độ, Tên, ID...)
  final double latitude;
  final double longitude;

  const CarerSOSAlertScreen({
    super.key,
    this.latitude = 10.7769,
    this.longitude = 106.7009,
  });

  @override
  State<CarerSOSAlertScreen> createState() => _CarerSOSAlertScreenState();
}

class _CarerSOSAlertScreenState extends State<CarerSOSAlertScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  // --- BẢNG MÀU CHUẨN TỪ HTML ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryContainer = Color(0xFF8E2900);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);

  @override
  void initState() {
    super.initState();
    // Khởi tạo hiệu ứng nhịp đập khẩn cấp
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1, milliseconds: 500),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // --- HÀM XỬ LÝ GỌI ĐIỆN ---
  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Không thể thực hiện cuộc gọi!")),
        );
      }
    }
  }

  // --- HÀM MỞ BẢN ĐỒ CHỈ ĐƯỜNG ---
  Future<void> _openMapDirections() async {
    final String googleMapsUrl =
        "https://www.google.com/maps/dir/?api=1&destination=${widget.latitude},${widget.longitude}";
    if (await canLaunchUrl(Uri.parse(googleMapsUrl))) {
      await launchUrl(Uri.parse(googleMapsUrl));
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: kBackground,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        child: Column(children: [_buildMapView(), _buildContentCanvas()]),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: kPrimary, size: 28),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        "CẢNH BÁO KHẨN CẤP",
        style: TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.bold,
          fontSize: 18,
          color: kTertiary,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
          onPressed: () {},
        ),
      ],
    );
  }

  // --- 1. KHU VỰC BẢN ĐỒ & AVATAR NHẤP NHÁY ---
  Widget _buildMapView() {
    return SizedBox(
      height: 400,
      width: double.infinity,
      child: Stack(
        children: [
          // Ảnh bản đồ mờ (Grayscale)
          Positioned.fill(
            child: ColorFiltered(
              colorFilter: const ColorFilter.matrix([
                0.2126,
                0.7152,
                0.0722,
                0,
                0,
                0.2126,
                0.7152,
                0.0722,
                0,
                0,
                0.2126,
                0.7152,
                0.0722,
                0,
                0,
                0,
                0,
                0,
                1,
                0,
              ]),
              child: Opacity(
                opacity: 0.9,
                child: Image.network(
                  'https://picsum.photos/seed/map/800/600', // Đặt ảnh map hoặc GoogleMap thực tế tại đây
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          // Thẻ địa chỉ nổi trên bản đồ
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(16),
                border: const Border(
                  left: BorderSide(color: kTertiary, width: 4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "VỊ TRÍ HIỆN TẠI",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: kTertiaryContainer,
                          letterSpacing: 1.0,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "123 Đường Lê Lợi, Quận 1",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: kOnSurface,
                        ),
                      ),
                      Text(
                        "TP. Hồ Chí Minh",
                        style: TextStyle(
                          fontSize: 12,
                          color: kOnSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      color: kPrimary,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.directions_rounded,
                        color: Colors.white,
                      ),
                      onPressed: _openMapDirections,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Avatar Ông Bà (Kèm hiệu ứng Pulse)
          Align(
            alignment: Alignment.center,
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Hiệu ứng tỏa sáng
                    Container(
                      width: 64 + (_pulseController.value * 40),
                      height: 64 + (_pulseController.value * 40),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kTertiary.withValues(
                          alpha: 1.0 - _pulseController.value,
                        ),
                      ),
                    ),
                    // Avatar chính
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: kTertiary, width: 4),
                        image: const DecorationImage(
                          image: NetworkImage(
                            'https://i.pravatar.cc/150?img=11',
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    // Icon còi báo động nhỏ góc dưới
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: kTertiary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.emergency_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- 2. KHU VỰC NỘI DUNG (Kéo đè lên bản đồ) ---
  Widget _buildContentCanvas() {
    return Transform.translate(
      offset: const Offset(0, -32), // Kéo khối này lên đè 32px vào bản đồ
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            _buildStatusCard(),
            const SizedBox(height: 16),
            _buildActionCluster(),
            const SizedBox(height: 24),
            _buildAssistantContacts(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: const Border(top: BorderSide(color: kTertiary, width: 4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 40,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: kTertiaryFixed,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.warning_rounded, color: kTertiary),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Bố Hùng đang cần hỗ trợ",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: kOnSurface,
                        ),
                      ),
                      SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: kOnSurfaceVariant,
                          ),
                          SizedBox(width: 4),
                          Text(
                            "Vừa xong",
                            style: TextStyle(
                              fontSize: 12,
                              color: kOnSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: kSurfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.battery_5_bar_rounded,
                      color: Colors.green.shade600,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      "82%",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Bảng sinh tồn Y tế
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kSurfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(
                          color: kOnSurfaceVariant.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "NHÓM MÁU",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: kOnSurfaceVariant,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "O+",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: kTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "TIỀN SỬ Y TẾ",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: kOnSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Cao huyết áp, Tiểu đường Type 2",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: kOnSurface,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCluster() {
    return Column(
      children: [
        // Nút Gọi 115 khổng lồ
        SizedBox(
          width: double.infinity,
          height: 72,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: kTertiary, // Màu đỏ khẩn cấp
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 5,
              shadowColor: kTertiary.withValues(alpha: 0.5),
            ),
            icon: const Icon(Icons.contact_emergency_rounded, size: 28),
            label: const Text(
              "GỌI CẤP CỨU (115)",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
            onPressed: () => _makePhoneCall('115'),
          ),
        ),
        const SizedBox(height: 16),
        // 2 Nút phụ trợ
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 64,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryContainer,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.call_rounded),
                  label: const Text(
                    "GỌI CHO BỐ",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () =>
                      _makePhoneCall('0912345678'), // Số điện thoại ông bà
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: SizedBox(
                height: 64,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kSecondaryContainer,
                    foregroundColor: kOnSecondaryContainer,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.near_me_rounded),
                  label: const Text(
                    "CHỈ ĐƯỜNG",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: _openMapDirections,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAssistantContacts() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "NGƯỜI LIÊN HỆ KHÁC",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: kOnSurfaceVariant,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 16),
          _buildContactRow(
            name: "Bs. Lan (Gia đình)",
            phone: "090 123 4567",
            avatarUrl: "https://i.pravatar.cc/150?img=5",
          ),
          const SizedBox(height: 12),
          _buildContactRow(
            name: "Công an Phường",
            phone: "028 113 0000",
            icon: Icons.local_police_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow({
    required String name,
    required String phone,
    String? avatarUrl,
    IconData? icon,
  }) {
    return InkWell(
      onTap: () => _makePhoneCall(phone),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: kSurfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 5,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                if (avatarUrl != null)
                  CircleAvatar(
                    backgroundImage: NetworkImage(avatarUrl),
                    radius: 20,
                  )
                else
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: kPrimary),
                  ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      phone,
                      style: const TextStyle(
                        fontSize: 12,
                        color: kOnSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Icon(Icons.call_rounded, color: kPrimary),
          ],
        ),
      ),
    );
  }
}

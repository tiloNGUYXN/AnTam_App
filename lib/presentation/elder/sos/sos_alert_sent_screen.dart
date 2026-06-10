import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SOSSuccessScreen extends StatefulWidget {
  const SOSSuccessScreen({super.key});

  @override
  State<SOSSuccessScreen> createState() => _SOSSuccessScreenState();
}

class _SOSSuccessScreenState extends State<SOSSuccessScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  // --- BẢNG MÀU CHUẨN TỪ HTML TAILWIND ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryContainer = Color(0xFF8E2900);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);

  @override
  void initState() {
    super.initState();
    // Tạo hiệu ứng nhấp nháy cho chấm định vị GPS
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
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
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          // 1. ẢNH NỀN BẢN ĐỒ MỜ (Map Overlay)
          Positioned.fill(
            child: Opacity(
              opacity: 0.4,
              child: Image.network(
                'https://picsum.photos/seed/map/800/1200', // Ảnh bản đồ minh họa
                fit: BoxFit.cover,
                colorBlendMode: BlendMode.saturation,
                color: Colors.grey, // Làm đen trắng bản đồ
              ),
            ),
          ),

          // Lớp phủ gradient trắng mờ lên trên bản đồ
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    kBackground.withValues(alpha: 0.7),
                    kBackground.withValues(alpha: 0.95),
                  ],
                ),
              ),
            ),
          ),

          // 2. NỘI DUNG CHÍNH CHÍNH GIỮA MÀN HÌNH
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Badge trạng thái GPS
                    _buildGPSBadge(),
                    const SizedBox(height: 32),

                    // Thẻ Thông báo Thành công
                    _buildSuccessCard(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),

      // 3. NÚT XÁC NHẬN "ĐÃ HIỂU" Ở ĐÁY MÀN HÌNH
      bottomNavigationBar: _buildBottomAction(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: kPrimary, size: 28),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        "Emergency SOS",
        style: TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.bold,
          fontSize: 24,
          color: kPrimary,
          letterSpacing: -0.5,
        ),
      ),
    );
  }

  Widget _buildGPSBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Chấm tròn nhấp nháy
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: kPrimary.withValues(
                    alpha: 0.5 + (_pulseController.value * 0.5),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: kPrimary.withValues(
                        alpha: _pulseController.value * 0.5,
                      ),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          const Text(
            "Đang xác định vị trí...",
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: kOnSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 40,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Icon Cảnh báo
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: kTertiaryContainer.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emergency_share_rounded,
              color: kTertiary,
              size: 48,
            ),
          ),
          const SizedBox(height: 32),

          // Tiêu đề
          const Text(
            "ĐÃ GỬI TÍN HIỆU",
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: kOnSurface,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          // Nội dung
          RichText(
            textAlign: TextAlign.center,
            text: const TextSpan(
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 18,
                color: kOnSurfaceVariant,
                height: 1.5,
              ),
              children: [
                TextSpan(
                  text:
                      "Tọa độ và tín hiệu khẩn cấp đã được gửi đến thiết bị của ",
                ),
                TextSpan(
                  text: "Người Thân",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: kOnSurface,
                  ),
                ),
                TextSpan(text: ". Hãy giữ bình tĩnh!"),
              ],
            ),
          ),
          const SizedBox(height: 40),

          // 2 Thẻ Bento hỗ trợ
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: kSurfaceContainerLow,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.share_location_rounded,
                        color: kSecondary,
                        size: 32,
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Tọa độ đã gửi",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: kOnSecondaryContainer,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: kSurfaceContainerLow,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.notifications_active_rounded,
                        color: kSecondary,
                        size: 32,
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Thông báo ưu tiên",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: kOnSecondaryContainer,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
          ),
          child: SafeArea(
            child: SizedBox(
              height: 64,
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: EdgeInsets.zero,
                ),
                // Tạo background gradient cho nút
                onPressed: () {
                  // Đóng màn hình Thành công và trở về Trang chủ
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                label: const Text(
                  "Đã hiểu",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ).wrapWithGradient(), // Sử dụng Extension bên dưới
            ),
          ),
        ),
      ),
    );
  }
}

// Extension nhỏ để tạo nút bấm Gradient
extension GradientButton on ElevatedButton {
  Widget wrapWithGradient() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00385E), Color(0xFF025082)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: this,
    );
  }
}

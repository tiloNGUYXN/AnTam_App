import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart'; // Bắt buộc để dùng Get.offAllNamed

// Kiểm tra lại đường dẫn tới file khai báo Route của bạn
import 'package:ungdung_antam/core/routes/app_routes.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // --- Bảng màu chuẩn từ Tailwind Config ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kPrimaryFixed = Color(0xFFCFE4FF);
  static const Color kSecondaryFixed = Color(0xFFD8E6DC);
  static const Color kSurfaceLowest = Color(0xFFFFFFFF);

  @override
  void initState() {
    super.initState();

    // THIẾT LẬP THỜI GIAN CHỜ (1 giây = 1000 milliseconds)
    Future.delayed(const Duration(milliseconds: 1000), () {
      // Kiểm tra xem màn hình này còn đang hiển thị không trước khi chuyển
      if (mounted) {
        // Dùng GetX đẩy sang màn hình Login và xóa lịch sử (không cho back lại)
        Get.offAllNamed(Routes.LOGIN);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Ẩn thanh trạng thái hệ thống
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: kPrimaryContainer,
      body: Stack(
        children: [
          // 1. Ánh sáng mờ nghệ thuật góc trên
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 384,
              height: 384,
              decoration: BoxDecoration(
                color: kPrimaryFixed.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                child: Container(color: Colors.transparent),
              ),
            ),
          ),

          // 2. Ánh sáng mờ nghệ thuật góc dưới
          Positioned(
            bottom: -100,
            right: -100,
            child: Container(
              width: 384,
              height: 384,
              decoration: BoxDecoration(
                color: kSecondaryFixed.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                child: Container(color: Colors.transparent),
              ),
            ),
          ),

          // 3. Đường gạch trang trí
          Positioned(
            top: 48,
            left: 48,
            child: Container(
              width: 128,
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.2),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 48,
            right: 48,
            child: Container(
              width: 128,
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.white.withValues(alpha: 0.2),
                  ],
                ),
              ),
            ),
          ),

          // 4. Nội dung chính: Logo và Branding
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Khối Logo
                Container(
                  width: 96,
                  height: 96,
                  margin: const EdgeInsets.only(bottom: 32),
                  decoration: BoxDecoration(
                    color: kSurfaceLowest,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 50,
                        offset: const Offset(0, 20),
                      ),
                    ],
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.monitor_heart_rounded,
                      size: 56,
                      color: kPrimary,
                    ),
                  ),
                ),

                // Tên ứng dụng
                const Text(
                  "An Tâm",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 12),

                // Slogan
                Text(
                  "Healthcare Sanctuary",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF8CC2FB).withValues(alpha: 0.8),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          // 5. Phần Bottom: Loading và Nhãn Trusted Care
          Positioned(
            bottom: 64,
            left: 0,
            right: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // HIỆU ỨNG LOADING THAY CHO NÚT BẤM
                // SizedBox(
                //   width: 32,
                //   height: 32,
                //   child: CircularProgressIndicator(
                //     color: Colors.white.withValues(alpha: 0.8),
                //     strokeWidth: 3,
                //   ),
                // ),
                const SizedBox(height: 32),

                // Nhãn Trusted Care (Glassmorphism)
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "TRUSTED CARE",
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.6),
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

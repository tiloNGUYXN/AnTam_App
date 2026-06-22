import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:ungdung_antam/firebase_options.dart';
import 'package:ungdung_antam/core/routes/app_routes.dart';
import 'package:ungdung_antam/core/services/notification_service.dart';

// Import cac cong vao chinh cua 3 phan he
import 'package:ungdung_antam/presentation/admin/web_admin_layout.dart';
import 'package:ungdung_antam/presentation/auth/forgot_password_screen.dart';
import 'package:ungdung_antam/presentation/auth/login_screen.dart';
import 'package:ungdung_antam/presentation/auth/onboarding_screen.dart';
import 'package:ungdung_antam/presentation/auth/register_screen.dart';
import 'package:ungdung_antam/presentation/caregiver/main_carer_layout.dart';
import 'package:ungdung_antam/presentation/elder/main_elder_layout.dart';
import 'package:ungdung_antam/presentation/shared/ai/chatbot/assistant_chatbot_view.dart';
import 'package:ungdung_antam/presentation/shared/ai/medicine_scanner/medicine_recognition_view.dart';
import 'package:ungdung_antam/presentation/shared/family_photo_screen.dart';
import 'package:ungdung_antam/presentation/shared/qr_scanner_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService.initLocalNotifications();
  await Hive.initFlutter();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'He sinh thai An Tam',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF00385E),
        fontFamily: 'Manrope',
      ),

      // Dieu huong can cu vao role
      home: const AppRootGate(),

      // Dinh nghia tat ca cac tram trong he thong
      getPages: [
        GetPage(name: Routes.ONBOARDING, page: () => const OnboardingScreen()),
        GetPage(name: Routes.LOGIN, page: () => const LoginScreen()),
        GetPage(name: Routes.REGISTER, page: () => const RegisterScreen()),
        GetPage(
          name: Routes.FORGOT_PASSWORD,
          page: () => const ForgotPasswordScreen(),
        ),

        // Cong chinh Con cai
        GetPage(name: Routes.CARER_MAIN, page: () => const MainCarerLayout()),

        // Cong chinh Cha me
        GetPage(name: Routes.ELDER_MAIN, page: () => const MainElderLayout()),

        // Cong chinh Admin
        GetPage(
          name: Routes.ADMIN_DASHBOARD,
          page: () => const WebAdminLayout(),
        ),

        // Cac tinh nang AI & Tien ich dung chung
        GetPage(name: Routes.AI_CAMERA, page: () => const CameraScreen()),
        GetPage(name: Routes.AI_CHATBOT, page: () => const ChatbotScreen()),
        GetPage(
          name: Routes.FAMILY_PHOTOS,
          page: () => const FamilyPhotosScreen(),
        ),
        GetPage(name: Routes.QR_SCANNER, page: () => const QRScannerScreen()),
      ],
    );
  }
}

class AppRootGate extends StatelessWidget {
  const AppRootGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF00385E),
                strokeWidth: 3,
              ),
            ),
          );
        }

        if (authSnapshot.hasData && authSnapshot.data != null) {
<<<<<<< HEAD
          final user = authSnapshot.data!;
          // Dang ky token FCM va trang thai thiet bi de admin theo doi realtime.
          NotificationService().initForUser(user.uid);

          return FutureBuilder<DocumentSnapshot>(
=======
          return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e
            future: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get(),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF00385E),
                      strokeWidth: 3,
                    ),
                  ),
                );
              }

              // Xu ly loi ket noi (mat mang, Firebase loi...)
              if (roleSnapshot.hasError) {
                return _buildErrorScreen(
                  'Loi ket noi du lieu. Vui long kiem tra internet.',
                );
              }

              // Xu ly khi tai khoan chua co ho so tren database
              if (!roleSnapshot.hasData || !roleSnapshot.data!.exists) {
                return _buildErrorScreen(
                  'Tai khoan nay chua co thong tin ho so tren he thong.',
                );
              }

              // Xu ly phan quyen dung
<<<<<<< HEAD
              final data = roleSnapshot.data!.data() as Map<String, dynamic>?;
=======
              final data = roleSnapshot.data!.data();
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e
              final role = (data?['role'] ?? 'unknown')
                  .toString()
                  .trim()
                  .toLowerCase();
<<<<<<< HEAD
              final disabled = data?['disabled'] == true;

              if (disabled) {
                return _buildErrorScreen(
                  'Tai khoan nay dang bi khoa. Vui long lien he quan tri vien.',
                );
              }

              if (kIsWeb) {
                if (role == 'admin') return const WebAdminLayout();
                return _buildErrorScreen(
                  'Trang web quan tri chi danh cho tai khoan admin.',
                );
              }

=======
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e
              if (role == 'elder') return const MainElderLayout();
              if (role == 'carer' || role == 'caregiver') {
                return const MainCarerLayout();
              }
              if (role == 'admin') {
                return _buildErrorScreen(
                  'Tai khoan admin vui long truy cap cong quan tri tren web.',
                );
              }

              // Truong hop vai tro la
              return _buildErrorScreen(
                "Tai khoan cua ban co vai tro '$role' chua duoc ho tro.",
              );
            },
          );
        }
        return const LoginScreen();
      },
    );
  }

  // Widget hien thi man hinh loi de khong bi ket
  Widget _buildErrorScreen(String message) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.red,
                size: 80,
              ),
              const SizedBox(height: 24),
              const Text(
                'Co loi xay ra!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 16),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00385E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => FirebaseAuth.instance.signOut(),
                  child: const Text(
                    'QUAY LAI DANG NHAP',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

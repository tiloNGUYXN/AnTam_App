// import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart';

// // Import 2 màn hình để rẽ nhánh
// import 'login_screen.dart'; // Sửa lại đường dẫn nếu cần
// import '../carer/home_screen.dart'; // Sửa lại đường dẫn nếu cần

// class AuthGate extends StatelessWidget {
//   const AuthGate({super.key});

//   @override
//   Widget build(BuildContext context) {
//     // StreamBuilder liên tục lắng nghe trạng thái đăng nhập của Firebase
//     return StreamBuilder<User?>(
//       stream: FirebaseAuth.instance.authStateChanges(),
//       builder: (context, snapshot) {

//         // 1. Đang tải/Kiểm tra dữ liệu
//         if (snapshot.connectionState == ConnectionState.waiting) {
//           return const Scaffold(
//             body: Center(child: CircularProgressIndicator(color: Color(0xFF00385E))),
//           );
//         }

//         // 2. ĐÃ ĐĂNG NHẬP: snapshot.hasData sẽ trả về true -> Cho vào thẳng App
//         if (snapshot.hasData) {
//           return const HomeScreen();
//         }

//         // 3. CHƯA ĐĂNG NHẬP (hoặc vừa Đăng xuất) -> Đẩy ra màn hình Login
//         return const LoginScreen();
//       },
//     );
//   }
// }

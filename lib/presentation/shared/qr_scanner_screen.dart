import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Import màn hình chính của Người con
import 'package:ungdung_antam/presentation/caregiver/main_carer_layout.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final TextEditingController _codeController = TextEditingController();
  bool _isProcessing = false;

  static const Color kPrimary = Color(0xFF00385E);

  // --- HÀM XỬ LÝ LIÊN KẾT BẰNG REALTIME DATABASE ---
  Future<void> _processLinking(String inputCode) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    String carerId = FirebaseAuth.instance.currentUser!.uid;
    String code = inputCode.trim().toUpperCase();

    try {
      // 1. Tìm mã trong Firestore
      DocumentSnapshot codeDoc = await FirebaseFirestore.instance
          .collection('active_codes')
          .doc(code)
          .get();

      if (codeDoc.exists) {
        String elderId = codeDoc.get('elderId');

        // 2. Thêm ID ông bà vào mảng linked_elders của người con
        await FirebaseFirestore.instance
            .collection('users')
            .doc(carerId)
            .update({
              'linked_elders': FieldValue.arrayUnion([elderId]),
            });

        // 3. Thêm ID người con vào hồ sơ ông bà
        await FirebaseFirestore.instance
            .collection('users')
            .doc(elderId)
            .update({'linked_carer': carerId});

        // 4. Xóa mã vừa dùng
        await FirebaseFirestore.instance
            .collection('active_codes')
            .doc(code)
            .delete();

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainCarerLayout()),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Mã không hợp lệ!")));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. CAMERA QUÉT MÃ
          MobileScanner(
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                if (barcode.rawValue != null) {
                  _processLinking(barcode.rawValue!);
                  break;
                }
              }
            },
          ),

          // 2. GIAO DIỆN PHỦ LÊN CAMERA (Khung ngắm quét)
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.6),
            ), // Làm tối xung quanh
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.greenAccent, width: 4),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),

          // 3. UI ĐIỀU HƯỚNG & NHẬP TAY
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  title: const Text(
                    "Quét mã QR kết nối",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  centerTitle: true,
                ),

                // KHUNG NHẬP MÃ BẰNG TAY (Fallback)
                Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Hoặc nhập mã liên kết 6 ký tự",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: kPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 8,
                        ),
                        decoration: InputDecoration(
                          hintText: "XXXXXX",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          counterText: "",
                        ),
                      ),
                      const SizedBox(height: 16),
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
                          onPressed: _isProcessing
                              ? null
                              : () => _processLinking(_codeController.text),
                          child: _isProcessing
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  "LIÊN KẾT NGAY",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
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
}

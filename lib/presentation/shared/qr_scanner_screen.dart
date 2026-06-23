import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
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
  final MobileScannerController _scannerController = MobileScannerController();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isProcessing = false;
  bool _isPickingImage = false;

  static const Color kPrimary = Color(0xFF00385E);

  @override
  void dispose() {
    _codeController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _pickQrFromGallery() async {
    if (_isProcessing || _isPickingImage) return;
    setState(() => _isPickingImage = true);

    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final capture = await _scannerController.analyzeImage(
        image.path,
        formats: [BarcodeFormat.qrCode],
      );
      final rawValue = capture?.barcodes
          .map((barcode) => barcode.rawValue)
          .whereType<String>()
          .firstWhere((value) => value.trim().isNotEmpty, orElse: () => '');

      if (rawValue == null || rawValue.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Không tìm thấy mã QR trong ảnh đã chọn."),
          ),
        );
        return;
      }

      await _processLinking(rawValue);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Không đọc được ảnh QR: $e")));
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  // Xu ly ma tu QR hoac nhap tay.
  Future<void> _processLinking(String inputCode) async {
    if (_isProcessing) return;

    final code = _extractPairingCode(inputCode);
    if (code == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Mã liên kết không hợp lệ.")),
      );
      return;
    }

    setState(() => _isProcessing = true);

    final carerId = FirebaseAuth.instance.currentUser!.uid;

    try {
      final firestore = FirebaseFirestore.instance;

      // 1. Tim ma trong active_codes.
      final codeDoc = await firestore
          .collection('active_codes')
          .doc(code)
          .get();

      if (codeDoc.exists) {
        final codeData = codeDoc.data() ?? {};
        final elderId = (codeData['elderId'] ?? '').toString();
        if (elderId.isEmpty) {
          throw Exception('Mã liên kết thiếu thông tin cha mẹ');
        }

        final expiresAt = codeData['expiresAt'];
        if (expiresAt is Timestamp &&
            expiresAt.toDate().isBefore(DateTime.now())) {
          await firestore.collection('active_codes').doc(code).delete();
          throw Exception('Mã liên kết đã hết hạn. Vui lòng tạo mã mới.');
        }

        final elderDoc = await firestore.collection('users').doc(elderId).get();
        if (!elderDoc.exists) {
          throw Exception('Không tìm thấy tài khoản cha mẹ');
        }

        final elderData = elderDoc.data() ?? {};
        final deviceId = _normalizeDeviceId(
          (codeData['deviceId'] ?? elderData['device_id'] ?? elderId)
              .toString(),
        );

        // 2. Luu device_id vao linked_elders de cac man SOS/geofence/suc khoe dung chung.
        await firestore.collection('users').doc(carerId).set({
          'linked_elders': FieldValue.arrayUnion([deviceId]),
          'linked_elder_uids': FieldValue.arrayUnion([elderId]),
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // 3. Luu nguoi cham soc vao ho so cha me, giu field cu de man QR biet da ket noi.
        await firestore.collection('users').doc(elderId).set({
          'device_id': deviceId,
          'linked_carer': carerId,
          'linked_carers': FieldValue.arrayUnion([carerId]),
          'pairing_status': 'linked',
          'linked_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // 4. Xoa ma vua dung de tranh lien ket nham lai.
        await firestore.collection('active_codes').doc(code).delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Liên kết tài khoản thành công!")),
          );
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

  String? _extractPairingCode(String rawValue) {
    final value = rawValue.trim().toUpperCase();
    if (value.isEmpty) return null;

    if (value.startsWith('ANTAM_PAIR:')) {
      final code = value.split(':').last.trim();
      return _isValidPairingCode(code) ? code : null;
    }

    if (_isValidPairingCode(value)) return value;

    final match = RegExp(
      r'(?<![A-Z0-9])[A-Z0-9]{6}(?![A-Z0-9])',
    ).firstMatch(value);
    final code = match?.group(0);
    return code != null && _isValidPairingCode(code) ? code : null;
  }

  bool _isValidPairingCode(String code) {
    return RegExp(r'^[A-Z0-9]{6}$').hasMatch(code);
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim().toUpperCase();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-$seed';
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
            controller: _scannerController,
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
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[a-zA-Z0-9]'),
                          ),
                          TextInputFormatter.withFunction((oldValue, newValue) {
                            return newValue.copyWith(
                              text: newValue.text.toUpperCase(),
                              selection: newValue.selection,
                            );
                          }),
                        ],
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
                        height: 52,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: kPrimary,
                            side: const BorderSide(color: kPrimary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: (_isProcessing || _isPickingImage)
                              ? null
                              : _pickQrFromGallery,
                          icon: _isPickingImage
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.photo_library_rounded),
                          label: Text(
                            _isPickingImage
                                ? "ĐANG ĐỌC ẢNH..."
                                : "CHỌN ẢNH QR TỪ ALBUM",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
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

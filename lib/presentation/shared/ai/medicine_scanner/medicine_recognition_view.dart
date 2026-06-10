import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:ungdung_antam/presentation/elder/reminders/manual_add_med_screen.dart';

// ==========================================
// MÀN HÌNH 1: CAMERA QUÉT THUỐC
// ==========================================
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  File? image;
  final ImagePicker _picker = ImagePicker();

  bool _isAnalyzing = false;
  String _loadingText = "";

  // --- API KEY GROQ ---
  final String _groqApiKey =
      '';

  // --- Bảng màu chuẩn từ Tailwind Config ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kOnTertiaryFixed = Color(0xFF390B00);

  Future pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null) return;
    setState(() => image = File(picked.path));
  }

  // --- LOGIC NHẬN DIỆN THUỐC ---
  Future<void> _analyzeImage() async {
    if (image == null) return;

    setState(() {
      _isAnalyzing = true;
      _loadingText = "Đang quét chữ...";
    });

    try {
      final inputImage = InputImage.fromFile(image!);
      final textRecognizer = TextRecognizer(
        script: TextRecognitionScript.latin,
      );
      final RecognizedText recognizedText = await textRecognizer.processImage(
        inputImage,
      );

      String scannedText = recognizedText.text.replaceAll('\n', ' ').trim();
      textRecognizer.close();

      if (scannedText.isEmpty) {
        throw Exception(
          "Không tìm thấy chữ nào trên ảnh. Bác vui lòng chụp rõ nét hơn nhé!",
        );
      }

      setState(() => _loadingText = "AI đang phân tích...");

      final prompt =
          '''
        Tôi vừa quét chữ trên một hộp thuốc thu được: "$scannedText".
        Bạn là Dược sĩ AI. Hãy phân tích và TRẢ VỀ ĐÚNG 1 ĐOẠN JSON duy nhất, không kèm markdown:
        {
          "name": "Tên thuốc (VD: Paracetamol 500mg)",
          "dosage_number": "Chỉ ghi số lượng uống 1 lần (VD: 01, 10)",
          "dosage_unit": "Đơn vị uống (VD: viên mỗi lần, ml/lần)",
          "usage_main": "Công dụng chính ngắn gọn (VD: Giảm đau, hạ sốt nhanh)",
          "usage_detail": "Giải thích thêm (VD: Dùng cho các triệu chứng đau đầu...)",
          "frequency_main": "Tần suất (VD: 3 lần / ngày)",
          "frequency_detail": "Chi tiết (VD: Sáng, Trưa, Tối sau khi ăn)",
          "warning": "Lưu ý nếu có, hoặc ghi: Chú ý uống đúng liều bác sĩ."
        }
      ''';

      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $_groqApiKey',
        },
        body: jsonEncode({
          "model": "llama-3.3-70b-versatile",
          "messages": [
            {"role": "user", "content": prompt},
          ],
          "temperature": 0.1,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        String aiResult = data['choices'][0]['message']['content'];

        aiResult = aiResult
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();
        final Map<String, dynamic> parsedData = jsonDecode(aiResult);

        if (!mounted) return;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AIResultScreen(
              image: image!,
              name: parsedData['name'] ?? "Không rõ",
              dosageNumber: parsedData['dosage_number'] ?? "01",
              dosageUnit: parsedData['dosage_unit'] ?? "viên",
              usageMain: parsedData['usage_main'] ?? "Đang cập nhật",
              usageDetail: parsedData['usage_detail'] ?? "",
              freqMain: parsedData['frequency_main'] ?? "Theo chỉ định",
              freqDetail: parsedData['frequency_detail'] ?? "",
              warning: parsedData['warning'] ?? "Kiểm tra kỹ đơn thuốc gốc.",
            ),
          ),
        );
      } else {
        throw Exception("Lỗi máy chủ AI");
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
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
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: kSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          "Nhận diện thuốc",
          style: TextStyle(
            color: kPrimary,
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: kSurfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: kPrimary,
              size: 20,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              "Chụp ảnh vỉ thuốc",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: kPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "Căn chỉnh vỉ thuốc vào khung hình để AI nhận diện và tự động lên lịch nhắc nhở.",
                textAlign: TextAlign.center,
                style: TextStyle(color: kOnSurfaceVariant, fontSize: 14),
              ),
            ),
            const SizedBox(height: 32),

            _buildCameraFrame(),
            const SizedBox(height: 32),

            if (image == null) ...[
              _buildPrimaryButton(
                label: "Mở Camera",
                icon: Icons.photo_camera_rounded,
                onPressed: () => pickImage(ImageSource.camera),
              ),
              const SizedBox(height: 16),
              _buildSecondaryButton(
                label: "Chọn từ thư viện",
                icon: Icons.image_rounded,
                onPressed: () => pickImage(ImageSource.gallery),
              ),
            ] else ...[
              _buildPrimaryButton(
                label: _isAnalyzing ? _loadingText : "Quét AI Nhận Diện",
                icon: _isAnalyzing
                    ? Icons.hourglass_empty_rounded
                    : Icons.document_scanner_rounded,
                onPressed: _isAnalyzing ? () {} : _analyzeImage,
                isLoading: _isAnalyzing,
              ),
              const SizedBox(height: 16),
              _buildSecondaryButton(
                label: "Chụp lại ảnh khác",
                icon: Icons.refresh_rounded,
                onPressed: () => pickImage(ImageSource.camera),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCameraFrame() {
    return SizedBox(
      width: 320,
      height: 320,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(40),
              child: image != null
                  ? Image.file(
                      image!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    )
                  : Container(
                      color: kSurfaceContainerLow,
                      child: const Center(
                        child: Icon(
                          Icons.camera_alt_rounded,
                          size: 48,
                          color: Colors.black12,
                        ),
                      ),
                    ),
            ),
          ),
          SizedBox(
            width: 256,
            height: 256,
            child: Stack(
              children: [
                _buildCorner(top: -4, left: -4, isTop: true, isLeft: true),
                _buildCorner(top: -4, right: -4, isTop: true, isLeft: false),
                _buildCorner(bottom: -4, left: -4, isTop: false, isLeft: true),
                _buildCorner(
                  bottom: -4,
                  right: -4,
                  isTop: false,
                  isLeft: false,
                ),
              ],
            ),
          ),
          Positioned(
            bottom: -16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: kTertiaryFixed,
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 4),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.document_scanner_rounded,
                    size: 16,
                    color: kOnTertiaryFixed,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "QUÉT TỰ ĐỘNG",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: kOnTertiaryFixed,
                      letterSpacing: 0.5,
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

  Widget _buildCorner({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required bool isTop,
    required bool isLeft,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border(
            top: isTop
                ? const BorderSide(color: kPrimary, width: 4)
                : BorderSide.none,
            bottom: !isTop
                ? const BorderSide(color: kPrimary, width: 4)
                : BorderSide.none,
            left: isLeft
                ? const BorderSide(color: kPrimary, width: 4)
                : BorderSide.none,
            right: !isLeft
                ? const BorderSide(color: kPrimary, width: 4)
                : BorderSide.none,
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(isTop && isLeft ? 12 : 0),
            topRight: Radius.circular(isTop && !isLeft ? 12 : 0),
            bottomLeft: Radius.circular(!isTop && isLeft ? 12 : 0),
            bottomRight: Radius.circular(!isTop && !isLeft ? 12 : 0),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    bool isLoading = false,
  }) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kPrimary, kPrimaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPressed,
        child: isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 24),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSecondaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: kSecondaryContainer,
          foregroundColor: kOnSecondaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// MÀN HÌNH 2: KẾT QUẢ AI BENTO BOX (CHỮ LỚN - ĐỘ TƯƠNG PHẢN CAO)
// ==========================================
class AIResultScreen extends StatelessWidget {
  final File image;
  final String name;
  final String dosageNumber;
  final String dosageUnit;
  final String usageMain;
  final String usageDetail;
  final String freqMain;
  final String freqDetail;
  final String warning;

  const AIResultScreen({
    super.key,
    required this.image,
    required this.name,
    required this.dosageNumber,
    required this.dosageUnit,
    required this.usageMain,
    required this.usageDetail,
    required this.freqMain,
    required this.freqDetail,
    required this.warning,
  });

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kSurfaceContainerHigh = Color(0xFFE6E8EA);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kOnTertiaryFixed = Color(0xFF390B00);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: kSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          "An Tâm Healthcare",
          style: TextStyle(
            color: kPrimary,
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w900,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: kPrimary, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: 40,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Kết quả quét thuốc",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: kPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Vui lòng kiểm tra lại thông tin bên dưới",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: kOnSurface,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 24),

            _buildScannedPhoto(),
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: kSurfaceContainerLowest,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "TÊN THUỐC",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kPrimary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: kOnSurface,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Divider(color: kSurfaceContainerHigh, thickness: 1),
                  const SizedBox(height: 24),

                  const Text(
                    "LIỀU LƯỢNG",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kPrimary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        dosageNumber,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: kOnSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          dosageUnit,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: kOnSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: kSurfaceContainerLowest,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.health_and_safety_rounded,
                        color: kPrimary,
                        size: 32,
                      ),
                      SizedBox(width: 12),
                      Text(
                        "CÔNG DỤNG",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: kPrimary,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    usageMain,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: kOnSurface,
                      height: 1.2,
                    ),
                  ),
                  if (usageDetail.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      usageDetail,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: kOnSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: kSurfaceContainerLowest,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "TẦN SUẤT",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kPrimary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    freqMain,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: kOnSurface,
                      height: 1.2,
                    ),
                  ),
                  if (freqDetail.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      freqDetail,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: kOnSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: kTertiaryFixed,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: kTertiary, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kTertiary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.warning_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text(
                        "Lưu ý quan trọng",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: kOnTertiaryFixed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    warning,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: kOnTertiaryFixed,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            Container(
              width: double.infinity,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kPrimary, kPrimaryContainer],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: kPrimary.withValues(alpha: 0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: () {
                  // ĐÃ ĐỒNG BỘ CHUẨN TÊN THAM SỐ VỚI AddMedicineScreen
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddMedicineScreen(
                        initialName: name,
                        initialDosage: '$dosageNumber $dosageUnit',
                        initialFrequency: [freqMain, freqDetail],
                        initialNote: warning,
                      ),
                    ),
                  );
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.event_note_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                    SizedBox(width: 12),
                    Text(
                      "Xác nhận & Thêm lịch",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 80,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: kSecondaryContainer,
                  foregroundColor: kOnSecondaryContainer,
                  side: BorderSide(
                    color: kSecondary.withValues(alpha: 0.2),
                    width: 2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code_scanner_rounded, size: 36),
                    SizedBox(width: 12),
                    Text(
                      "Quét lại thuốc khác",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannedPhoto() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.file(image, fit: BoxFit.cover),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.5),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 16,
            left: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: kSecondaryContainer.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, color: kSecondary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    "Ảnh quét thành công",
                    style: TextStyle(
                      color: kOnSecondaryContainer,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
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

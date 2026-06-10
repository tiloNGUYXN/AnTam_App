import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class HealthDiagnosisScreen extends StatefulWidget {
  const HealthDiagnosisScreen({super.key});

  @override
  State<HealthDiagnosisScreen> createState() => _HealthDiagnosisScreenState();
}

class _HealthDiagnosisScreenState extends State<HealthDiagnosisScreen> {
  String? _elderDeviceId;
  bool _isAnalyzing = false;
  String _aiAnalysis = "Đang chờ dữ liệu để phân tích...";
  Map<String, dynamic>? _latestVitals;

  final String _groqApiKey =
      '';

  // --- BẢNG MÀU CHUẨN ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kInversePrimary = Color(0xFF9ACBFF);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSecondaryFixed = Color(0xFFD8E6DC);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kOnTertiaryFixed = Color(0xFF390B00);
  static const Color kOutlineVariant = Color(0xFFC1C7D0);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final linked = userDoc.data()?['linked_elders'] as List?;
    if (linked != null && linked.isNotEmpty) {
      setState(() {
        _elderDeviceId = linked[0];
      });
      _fetchLatestVitals();
    }
  }

  void _fetchLatestVitals() {
    FirebaseFirestore.instance
        .collection('health_metrics')
        .where('device_id', isEqualTo: _elderDeviceId)
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots()
        .listen((snapshot) {
          if (snapshot.docs.isNotEmpty) {
            setState(() {
              _latestVitals = snapshot.docs.first.data();
            });
            _runAIAnalysis();
          }
        });
  }

  Future<void> _runAIAnalysis() async {
    if (_latestVitals == null) return;

    setState(() => _isAnalyzing = true);

    final systolic = _latestVitals!['systolic'];
    final diastolic = _latestVitals!['diastolic'];
    final heartRate = _latestVitals!['heart_rate'];

    final prompt =
        '''
      Bạn là Chuyên gia Y tế AI An Tâm. Hãy phân tích chỉ số sức khỏe sau của người cao tuổi:
      - Huyết áp: $systolic/$diastolic mmHg
      - Nhịp tim: $heartRate BPM
      
      Hãy đưa ra nhận xét ngắn gọn (khoảng 2-3 câu), xưng "cháu" gọi "bác". 
      Nếu chỉ số nguy hiểm, hãy cảnh báo ngay. Nếu ổn định, hãy động viên.
      Trả lời bằng tiếng Việt ấm áp, chuyên nghiệp.
    ''';

    try {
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
          "temperature": 0.3,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        setState(() {
          _aiAnalysis = data['choices'][0]['message']['content'];
        });
      }
    } catch (e) {
      setState(() => _aiAnalysis = "Lỗi khi phân tích dữ liệu: $e");
    } finally {
      setState(() => _isAnalyzing = false);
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
      body: _elderDeviceId == null
          ? const Center(child: Text("Chưa kết nối thiết bị cha mẹ."))
          : SingleChildScrollView(
              padding: const EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: 120,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPageTitle(),
                  const SizedBox(height: 24),
                  if (_latestVitals != null &&
                      (_latestVitals!['systolic'] > 140 ||
                          _latestVitals!['systolic'] < 90))
                    _buildUrgentAlert(),
                  const SizedBox(height: 24),
                  _buildVitalsSection(),
                  const SizedBox(height: 24),
                  _buildAIDiagnosis(),
                  const SizedBox(height: 24),
                  _buildRecommendations(),
                ],
              ),
            ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: kBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 24,
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: kOutlineVariant.withValues(alpha: 0.5),
                width: 2,
              ),
            ),
            child: const CircleAvatar(
              backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=47'),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            "An Tâm Analytics",
            style: TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: kPrimary,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: kPrimary),
          onPressed: _runAIAnalysis,
        ),
      ],
    );
  }

  Widget _buildPageTitle() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Chẩn đoán Sức khỏe",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: kPrimary,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: 8),
        Text(
          "Dữ liệu được cập nhật thời gian thực",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: kOnSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildUrgentAlert() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kTertiaryFixed,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_rounded, color: kTertiary, size: 28),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Cảnh báo Huyết áp",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: kOnTertiaryFixed,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Huyết áp vừa đo có dấu hiệu bất thường. Hãy liên hệ với bác sĩ hoặc nhắc người thân nghỉ ngơi.",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: kOnTertiaryFixed,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVitalsSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Chỉ số Vừa đo",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 20),
          _buildVitalCard(
            title: "Huyết áp",
            value: _latestVitals != null
                ? "${_latestVitals!['systolic']}/${_latestVitals!['diastolic']}"
                : "--/--",
            unit: "mmHg",
            icon: Icons.favorite_rounded,
            trendIcon: Icons.trending_up_rounded,
            trendColor: kTertiary,
          ),
          const SizedBox(height: 12),
          _buildVitalCard(
            title: "Nhịp tim",
            value: _latestVitals != null
                ? "${_latestVitals!['heart_rate']}"
                : "--",
            unit: "BPM",
            icon: Icons.monitor_heart_rounded,
            trendIcon: Icons.trending_flat_rounded,
            trendColor: kSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildVitalCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required IconData trendIcon,
    required Color trendColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: kSecondaryFixed,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: kPrimary),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: kOnSurfaceVariant,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: kPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        unit,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: kOnSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          Icon(trendIcon, color: trendColor, size: 28),
        ],
      ),
    );
  }

  Widget _buildAIDiagnosis() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kPrimary, kPrimaryContainer],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology_rounded, color: kInversePrimary),
              SizedBox(width: 8),
              Text(
                "AI Phân tích & Gợi ý",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kInversePrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isAnalyzing)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "\"$_aiAnalysis\"",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(color: Colors.white24),
                const SizedBox(height: 12),
                const Text(
                  "💡 GỢI Ý CHĂM SÓC DÀNH CHO BÁC:",
                  style: TextStyle(
                    color: kInversePrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                _buildAISuggestionItem(
                  "Nhắc bác uống thêm nước ấm vào buổi sáng.",
                ),
                _buildAISuggestionItem("Hạn chế đồ ăn mặn trong bữa tối nay."),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildAISuggestionItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline,
            color: kInversePrimary,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_rounded, color: kSecondary),
              SizedBox(width: 8),
              Text(
                "Lời khuyên Y tế",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildRecommendationCard(
            title: "Khuyên dùng ít muối",
            desc: "Giảm lượng natri giúp kiểm soát huyết áp sáng sớm.",
            icon: Icons.restaurant_rounded,
          ),
          const SizedBox(height: 12),
          _buildRecommendationCard(
            title: "Duy trì đi bộ",
            desc: "30 phút mỗi chiều tối giúp ổn định nhịp tim.",
            icon: Icons.directions_walk_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationCard({
    required String title,
    required String desc,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: kSecondaryFixed,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: kPrimary, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: kOnSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 13,
                    color: kOnSurfaceVariant,
                    height: 1.4,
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

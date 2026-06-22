import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class HealthDiagnosisScreen extends StatefulWidget {
  const HealthDiagnosisScreen({super.key});

  @override
  State<HealthDiagnosisScreen> createState() => _HealthDiagnosisScreenState();
}

class _HealthDiagnosisScreenState extends State<HealthDiagnosisScreen> {
  String? _linkedElderId;
  String? _recordDeviceId;
  bool _isLoadingLink = true;
  bool _isAnalyzingWithApi = false;
  String? _apiAnalysis;

  // De trong API key tai day, khi can dung that thi dien key vao.
  static const String _groqApiKey = '';
  static const String _groqEndpoint =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String _groqModel = 'llama-3.3-70b-versatile';

  // Bang mau dong bo voi man hinh caregiver hien co.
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
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kOutlineVariant = Color(0xFFC1C7D0);
  static const Color kDanger = Color(0xFFD32F2F);
  static const Color kWarning = Color(0xFFF57C00);
  static const Color kSuccess = Color(0xFF00A63E);

  @override
  void initState() {
    super.initState();
    _loadLinkedElder();
  }

  Future<void> _loadLinkedElder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() => _isLoadingLink = false);
      return;
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = userDoc.data() ?? {};
      final role = (data['role'] ?? '').toString();
      final linked = data['linked_elders'];
      final linkedUids = data['linked_elder_uids'];

      if (role == 'elder') {
        final deviceId = _normalizeDeviceId(
          (data['device_id'] ?? user.uid).toString(),
        );
        if ((data['device_id'] ?? '').toString().isEmpty) {
          await userDoc.reference.set({
            'device_id': deviceId,
          }, SetOptions(merge: true));
        }
        if (!mounted) return;
        setState(() {
          _linkedElderId = user.uid;
          _recordDeviceId = deviceId;
          _isLoadingLink = false;
        });
        return;
      }

      if (linked is List && linked.isNotEmpty) {
        final linkedId = linked.first.toString();
        if (!mounted) return;
        setState(() {
          _linkedElderId = linkedId;
          _recordDeviceId = _normalizeDeviceId(linkedId);
          _isLoadingLink = false;
        });
      } else if (linkedUids is List && linkedUids.isNotEmpty) {
        final elderUid = linkedUids.first.toString();
        final deviceId = await _loadDeviceIdFromElderUid(elderUid);
        if (!mounted) return;
        setState(() {
          _linkedElderId = elderUid;
          _recordDeviceId = deviceId;
          _isLoadingLink = false;
        });
      } else {
        if (!mounted) return;
        setState(() => _isLoadingLink = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingLink = false);
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _healthMetricsStream() {
    return FirebaseFirestore.instance
        .collection('health_metrics')
        .where('device_id', isEqualTo: _recordDeviceId)
        .snapshots();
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
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoadingLink) {
      return const Center(child: CircularProgressIndicator(color: kPrimary));
    }

    if (_recordDeviceId == null) {
      return _buildStateMessage(
        icon: Icons.link_off_rounded,
        title: 'Chưa liên kết người thân',
        message: 'Hãy liên kết tài khoản người cao tuổi để xem phân tích.',
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _healthMetricsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: kPrimary),
          );
        }

        if (snapshot.hasError) {
          return _buildStateMessage(
            icon: Icons.error_outline_rounded,
            title: 'Không tải được báo cáo',
            message: 'Vui lòng kiểm tra kết nối Firestore và thử lại.',
          );
        }

        final records = _sortRecords(
          snapshot.data?.docs.map((doc) => doc.data()).toList() ??
              <Map<String, dynamic>>[],
        ).take(20).toList();

        if (records.isEmpty) {
          return _buildStateMessage(
            icon: Icons.monitor_heart_outlined,
            title: 'Chưa có chỉ số sức khỏe',
            message: 'Khi người cao tuổi nhập chỉ số, báo cáo sẽ tự cập nhật.',
          );
        }

        final latestVitals = records.first;
        final risk = _evaluateRisk(latestVitals);

        return SingleChildScrollView(
          padding: const EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: 120,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPageTitle(records.length),
              const SizedBox(height: 24),
              if (risk.level != 'normal') ...[
                _buildUrgentAlert(risk),
                const SizedBox(height: 24),
              ],
              _buildVitalsSection(latestVitals),
              const SizedBox(height: 24),
              _buildOverviewReport(latestVitals, records, risk),
              const SizedBox(height: 24),
              _buildTrendSection(records),
              const SizedBox(height: 24),
              _buildRecommendations(records, risk),
            ],
          ),
        );
      },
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
          const Expanded(
            child: Text(
              'An Tâm Analytics',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: kPrimary,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Tải lại liên kết',
          icon: const Icon(Icons.refresh_rounded, color: kPrimary),
          onPressed: _loadLinkedElder,
        ),
      ],
    );
  }

  Widget _buildPageTitle(int recordCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Báo cáo sức khỏe',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: kPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Theo dõi realtime từ ${_recordDeviceId ?? _linkedElderId} • $recordCount lần đo gần nhất',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: kOnSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildUrgentAlert(_HealthRisk risk) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: risk.backgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: risk.color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(risk.icon, color: risk.color, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  risk.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: risk.color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  risk.message,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: risk.color,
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

  Widget _buildVitalsSection(Map<String, dynamic> latestVitals) {
    final systolic = _readInt(latestVitals, ['systolic']);
    final diastolic = _readInt(latestVitals, ['diastolic']);
    final heartRate = _readInt(latestVitals, ['heart_rate', 'heartRate']);
    final spo2 = _readInt(latestVitals, ['spo2', 'spO2']);
    final bloodSugar = _readDouble(latestVitals, ['blood_sugar', 'bloodSugar']);
    final weight = _readDouble(latestVitals, ['weight']);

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
            'Chỉ số vừa đo',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 20),
          _buildVitalCard(
            title: 'Huyết áp',
            value:
                '${systolic?.toString() ?? '--'}/${diastolic?.toString() ?? '--'}',
            unit: 'mmHg',
            icon: Icons.favorite_rounded,
            status: _bpStatus(systolic, diastolic),
          ),
          const SizedBox(height: 12),
          _buildVitalCard(
            title: 'Nhịp tim',
            value: heartRate?.toString() ?? '--',
            unit: 'BPM',
            icon: Icons.monitor_heart_rounded,
            status: _heartRateStatus(heartRate),
          ),
          const SizedBox(height: 12),
          _buildVitalCard(
            title: 'SpO2',
            value: spo2?.toString() ?? '--',
            unit: '%',
            icon: Icons.air_rounded,
            status: _spo2Status(spo2),
          ),
          const SizedBox(height: 12),
          _buildVitalCard(
            title: 'Đường huyết',
            value: bloodSugar == null ? '--' : _formatNumber(bloodSugar),
            unit: 'mmol/L',
            icon: Icons.bloodtype_rounded,
            status: const _VitalStatus('Theo dõi', kPrimary),
          ),
          if (weight != null) ...[
            const SizedBox(height: 12),
            _buildVitalCard(
              title: 'Cân nặng',
              value: _formatNumber(weight),
              unit: 'kg',
              icon: Icons.monitor_weight_rounded,
              status: const _VitalStatus('Ghi nhận', kPrimary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVitalCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required _VitalStatus status,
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
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: status.color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: status.color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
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
                    Flexible(
                      child: Text(
                        value,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: kPrimary,
                        ),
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
          ),
          _buildStatusBadge(status.label, status.color),
        ],
      ),
    );
  }

  Widget _buildOverviewReport(
    Map<String, dynamic> latestVitals,
    List<Map<String, dynamic>> records,
    _HealthRisk risk,
  ) {
    final avgSystolic = _average(records, (item) {
      return _readInt(item, ['systolic'])?.toDouble();
    });
    final avgDiastolic = _average(records, (item) {
      return _readInt(item, ['diastolic'])?.toDouble();
    });
    final avgHeartRate = _average(records, (item) {
      return _readInt(item, ['heart_rate', 'heartRate'])?.toDouble();
    });
    final avgSpo2 = _average(records, (item) {
      return _readInt(item, ['spo2', 'spO2'])?.toDouble();
    });
    final score = _riskScore(latestVitals);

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
              Icon(Icons.analytics_rounded, color: kInversePrimary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Phân tích tổng quan',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kInversePrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isAnalyzingWithApi)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              ),
            )
          else
            Text(
              _apiAnalysis ?? _buildAnalysisText(latestVitals, records, risk),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                height: 1.6,
              ),
            ),
          const SizedBox(height: 18),
          const Divider(color: Colors.white24),
          const SizedBox(height: 14),
          _buildReportLine('Điểm rủi ro hiện tại', '$score/100'),
          _buildReportLine(
            'Huyết áp trung bình',
            avgSystolic == null || avgDiastolic == null
                ? '--/-- mmHg'
                : '${avgSystolic.round()}/${avgDiastolic.round()} mmHg',
          ),
          _buildReportLine(
            'Nhịp tim trung bình',
            avgHeartRate == null ? '-- BPM' : '${avgHeartRate.round()} BPM',
          ),
          _buildReportLine(
            'SpO2 trung bình',
            avgSpo2 == null ? '--%' : '${avgSpo2.round()}%',
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isAnalyzingWithApi
                  ? null
                  : () => _runApiAnalysis(latestVitals, records),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white38),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(
                _groqApiKey.trim().isEmpty
                    ? 'API đang để trống'
                    : 'Phân tích bằng API',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendSection(List<Map<String, dynamic>> records) {
    if (records.length < 2) {
      return _buildInfoCard(
        icon: Icons.timeline_rounded,
        title: 'Xu hướng sức khỏe',
        message:
            'Cần ít nhất 2 lần đo để so sánh xu hướng. Dữ liệu mới sẽ được cập nhật tự động.',
      );
    }

    final latest = records.first;
    final previous = records[1];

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
              Icon(Icons.timeline_rounded, color: kSecondary),
              SizedBox(width: 8),
              Text(
                'Xu hướng gần nhất',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildTrendItem(
            label: 'Huyết áp tâm thu',
            latest: _readInt(latest, ['systolic']),
            previous: _readInt(previous, ['systolic']),
            unit: 'mmHg',
          ),
          _buildTrendItem(
            label: 'Nhịp tim',
            latest: _readInt(latest, ['heart_rate', 'heartRate']),
            previous: _readInt(previous, ['heart_rate', 'heartRate']),
            unit: 'BPM',
          ),
          _buildTrendItem(
            label: 'SpO2',
            latest: _readInt(latest, ['spo2', 'spO2']),
            previous: _readInt(previous, ['spo2', 'spO2']),
            unit: '%',
          ),
        ],
      ),
    );
  }

  Widget _buildTrendItem({
    required String label,
    required int? latest,
    required int? previous,
    required String unit,
  }) {
    final diff = latest == null || previous == null ? null : latest - previous;
    final color = diff == null || diff.abs() <= 1
        ? kSecondary
        : diff > 0
        ? kWarning
        : kSuccess;
    final icon = diff == null || diff.abs() <= 1
        ? Icons.trending_flat_rounded
        : diff > 0
        ? Icons.trending_up_rounded
        : Icons.trending_down_rounded;
    final text = diff == null
        ? 'Chưa đủ dữ liệu'
        : diff.abs() <= 1
        ? 'Ổn định'
        : '${diff > 0 ? 'Tăng' : 'Giảm'} ${diff.abs()} $unit';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: kOnSurface,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(
    List<Map<String, dynamic>> records,
    _HealthRisk risk,
  ) {
    final recommendations = _recommendationsFor(records.first, risk);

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
                'Gợi ý chăm sóc',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...recommendations.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildRecommendationCard(
                title: item.title,
                desc: item.desc,
                icon: item.icon,
              ),
            ),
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

  Widget _buildStatusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: kPrimary, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: kPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: const TextStyle(
                    color: kOnSurfaceVariant,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStateMessage({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: kPrimary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kOnSurfaceVariant,
                fontSize: 15,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildAnalysisText(
    Map<String, dynamic> latestVitals,
    List<Map<String, dynamic>> records,
    _HealthRisk risk,
  ) {
    final measuredAt = _dateFromMap(latestVitals);
    final timeText = measuredAt == null
        ? 'lần đo mới nhất'
        : DateFormat('HH:mm, dd/MM/yyyy').format(measuredAt);
    final score = _riskScore(latestVitals);

    if (risk.level == 'emergency') {
      return 'Chỉ số lúc $timeText đang ở mức khẩn cấp, điểm rủi ro $score/100. Người con nên gọi ngay cho người thân, kiểm tra triệu chứng và cân nhắc liên hệ cấp cứu hoặc bác sĩ.';
    }

    if (risk.level == 'danger') {
      return 'Chỉ số lúc $timeText có dấu hiệu nguy hiểm, điểm rủi ro $score/100. Hãy nhắc người thân nghỉ ngơi, đo lại sau vài phút và theo dõi sát các triệu chứng bất thường.';
    }

    if (risk.level == 'warning') {
      return 'Chỉ số lúc $timeText cần chú ý, điểm rủi ro $score/100. Huyết áp đang cao hơn ngưỡng khuyến nghị nên cần giảm vận động mạnh, uống nước và đo lại.';
    }

    return 'Chỉ số lúc $timeText đang ổn định, điểm rủi ro $score/100. Tiếp tục duy trì lịch uống thuốc, vận động nhẹ và cập nhật chỉ số đều đặn để theo dõi xu hướng.';
  }

  Future<void> _runApiAnalysis(
    Map<String, dynamic> latestVitals,
    List<Map<String, dynamic>> records,
  ) async {
    if (_groqApiKey.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'API key dang de trong. Ban co the dien sau trong file.',
          ),
        ),
      );
      return;
    }

    final systolic = _readInt(latestVitals, ['systolic']);
    final diastolic = _readInt(latestVitals, ['diastolic']);
    final heartRate = _readInt(latestVitals, ['heart_rate', 'heartRate']);
    final spo2 = _readInt(latestVitals, ['spo2', 'spO2']);
    final bloodSugar = _readDouble(latestVitals, ['blood_sugar', 'bloodSugar']);
    final weight = _readDouble(latestVitals, ['weight']);

    final prompt =
        '''
Ban la tro ly y te cua ung dung An Tam. Hay viet bao cao ngan gon bang tieng Viet cho nguoi con dang cham soc nguoi cao tuoi.

Du lieu moi nhat:
- Huyet ap: ${systolic ?? '--'}/${diastolic ?? '--'} mmHg
- Nhip tim: ${heartRate ?? '--'} BPM
- SpO2: ${spo2 ?? '--'}%
- Duong huyet: ${bloodSugar == null ? '--' : _formatNumber(bloodSugar)} mmol/L
- Can nang: ${weight == null ? '--' : _formatNumber(weight)} kg
- So lan do gan nhat dang tong hop: ${records.length}

Yeu cau:
- 2 den 3 cau, am ap, chuyen nghiep.
- Neu chi so nguy hiem thi canh bao ro viec goi nguoi than/ bac si.
- Khong chan doan benh, chi dua ra khuyen nghi theo doi va cham soc.
''';

    setState(() => _isAnalyzingWithApi = true);
    try {
      final response = await http.post(
        Uri.parse(_groqEndpoint),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $_groqApiKey',
        },
        body: jsonEncode({
          'model': _groqModel,
          'messages': [
            {'role': 'user', 'content': prompt},
          ],
          'temperature': 0.3,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('API tra ve ma loi ${response.statusCode}');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final content = data['choices']?[0]?['message']?['content'];
      if (content is! String || content.trim().isEmpty) {
        throw Exception('API khong tra ve noi dung hop le');
      }

      if (!mounted) return;
      setState(() => _apiAnalysis = content.trim());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Khong goi duoc API: $e')));
    } finally {
      if (mounted) {
        setState(() => _isAnalyzingWithApi = false);
      }
    }
  }

  List<_Recommendation> _recommendationsFor(
    Map<String, dynamic> latestVitals,
    _HealthRisk risk,
  ) {
    final systolic = _readInt(latestVitals, ['systolic']);
    final diastolic = _readInt(latestVitals, ['diastolic']);
    final heartRate = _readInt(latestVitals, ['heart_rate', 'heartRate']);
    final spo2 = _readInt(latestVitals, ['spo2', 'spO2']);
    final items = <_Recommendation>[];

    if (risk.level == 'emergency') {
      items.add(
        const _Recommendation(
          'Liên hệ khẩn cấp',
          'Gọi người thân ngay, xác nhận vị trí và chuẩn bị liên hệ cơ sở y tế nếu có đau ngực, khó thở hoặc lơ mơ.',
          Icons.emergency_share_rounded,
        ),
      );
    }

    if ((systolic != null && systolic >= 140) ||
        (diastolic != null && diastolic >= 90)) {
      items.add(
        const _Recommendation(
          'Theo dõi huyết áp',
          'Nhắc người thân ngồi nghỉ 5-10 phút, hạn chế đồ mặn và đo lại huyết áp để xác nhận.',
          Icons.favorite_rounded,
        ),
      );
    }

    if (spo2 != null && spo2 < 92) {
      items.add(
        const _Recommendation(
          'Kiểm tra hô hấp',
          'Nhắc người thân ngồi thẳng, thở chậm, kiểm tra đầu đo SpO2 và liên hệ bác sĩ nếu chỉ số vẫn thấp.',
          Icons.air_rounded,
        ),
      );
    }

    if (heartRate != null && (heartRate > 130 || heartRate < 50)) {
      items.add(
        const _Recommendation(
          'Theo dõi nhịp tim',
          'Kiểm tra mệt, chóng mặt, hồi hộp hoặc đau ngực. Nếu triệu chứng kéo dài, nên liên hệ bác sĩ.',
          Icons.monitor_heart_rounded,
        ),
      );
    }

    items.addAll(const [
      _Recommendation(
        'Duy trì uống thuốc',
        'Kiểm tra lịch thuốc trong ngày và nhắc xác nhận sau mỗi cữ để thống kê tuân thủ chính xác.',
        Icons.medication_rounded,
      ),
      _Recommendation(
        'Cập nhật chỉ số định kỳ',
        'Nên nhập thêm chỉ số sau ăn, sau vận động hoặc khi có triệu chứng để báo cáo có ngữ cảnh hơn.',
        Icons.edit_note_rounded,
      ),
    ]);

    return items.take(4).toList();
  }

  _HealthRisk _evaluateRisk(Map<String, dynamic> data) {
    final systolic = _readInt(data, ['systolic']);
    final diastolic = _readInt(data, ['diastolic']);
    final heartRate = _readInt(data, ['heart_rate', 'heartRate']);
    final spo2 = _readInt(data, ['spo2', 'spO2']);

    if ((systolic != null && systolic >= 180) ||
        (diastolic != null && diastolic >= 120)) {
      return const _HealthRisk(
        level: 'emergency',
        title: 'Cảnh báo khẩn cấp',
        message:
            'Huyết áp đạt ngưỡng khẩn cấp. Hãy gọi cho người thân và liên hệ y tế nếu có triệu chứng bất thường.',
        color: kDanger,
        backgroundColor: kTertiaryFixed,
        icon: Icons.emergency_rounded,
      );
    }

    if ((spo2 != null && spo2 < 92) ||
        (heartRate != null && (heartRate > 130 || heartRate < 50))) {
      return const _HealthRisk(
        level: 'danger',
        title: 'Cảnh báo nguy hiểm',
        message:
            'SpO2 hoặc nhịp tim đang ngoài ngưỡng an toàn. Cần kiểm tra lại ngay và theo dõi sát.',
        color: kDanger,
        backgroundColor: Color(0xFFFFEBEE),
        icon: Icons.warning_rounded,
      );
    }

    if ((systolic != null && systolic >= 140) ||
        (diastolic != null && diastolic >= 90)) {
      return const _HealthRisk(
        level: 'warning',
        title: 'Cảnh báo cần chú ý',
        message:
            'Huyết áp đang cao hơn mức khuyến nghị. Nên nhắc người thân nghỉ ngơi và đo lại.',
        color: kWarning,
        backgroundColor: Color(0xFFFFF3E0),
        icon: Icons.report_problem_rounded,
      );
    }

    return const _HealthRisk(
      level: 'normal',
      title: 'Ổn định',
      message: 'Các chỉ số mới nhất đang trong vùng theo dõi an toàn.',
      color: kSuccess,
      backgroundColor: Color(0xFFE8F5E9),
      icon: Icons.verified_rounded,
    );
  }

  int _riskScore(Map<String, dynamic> data) {
    final risk = _evaluateRisk(data).level;
    if (risk == 'emergency') return 95;
    if (risk == 'danger') return 80;
    if (risk == 'warning') return 55;
    return 15;
  }

  _VitalStatus _bpStatus(int? systolic, int? diastolic) {
    if ((systolic != null && systolic >= 180) ||
        (diastolic != null && diastolic >= 120)) {
      return const _VitalStatus('Khẩn cấp', kDanger);
    }
    if ((systolic != null && systolic >= 140) ||
        (diastolic != null && diastolic >= 90)) {
      return const _VitalStatus('Cần chú ý', kWarning);
    }
    return const _VitalStatus('Ổn định', kSuccess);
  }

  _VitalStatus _heartRateStatus(int? heartRate) {
    if (heartRate == null) return const _VitalStatus('Chưa có', kSecondary);
    if (heartRate > 130 || heartRate < 50) {
      return const _VitalStatus('Nguy hiểm', kDanger);
    }
    return const _VitalStatus('Ổn định', kSuccess);
  }

  _VitalStatus _spo2Status(int? spo2) {
    if (spo2 == null) return const _VitalStatus('Chưa có', kSecondary);
    if (spo2 < 92) return const _VitalStatus('Nguy hiểm', kDanger);
    return const _VitalStatus('Ổn định', kSuccess);
  }

  double? _average(
    List<Map<String, dynamic>> records,
    double? Function(Map<String, dynamic> item) pick,
  ) {
    final values = records.map(pick).whereType<double>().toList();
    if (values.isEmpty) return null;
    final total = values.fold<double>(0, (totalValue, item) {
      return totalValue + item;
    });
    return total / values.length;
  }

  int? _readInt(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is int) return value;
      if (value is num) return value.round();
      if (value is String) {
        final parsed = double.tryParse(value.replaceAll(',', '.'));
        if (parsed != null) return parsed.round();
      }
    }
    return null;
  }

  double? _readDouble(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.replaceAll(',', '.'));
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  DateTime? _dateFromMap(Map<String, dynamic> data) {
    final value = data['measured_at'] ?? data['timestamp'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  Future<String?> _loadDeviceIdFromElderUid(String elderUid) async {
    final elderDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(elderUid)
        .get();
    final data = elderDoc.data();
    if (data == null) return _normalizeDeviceId(elderUid);
    return _normalizeDeviceId((data['device_id'] ?? elderUid).toString());
  }

  List<Map<String, dynamic>> _sortRecords(List<Map<String, dynamic>> records) {
    final sorted = [...records];
    sorted.sort((a, b) {
      final aDate = _dateFromMap(a) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = _dateFromMap(b) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return sorted;
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toStringAsFixed(1);
  }
}

class _HealthRisk {
  const _HealthRisk({
    required this.level,
    required this.title,
    required this.message,
    required this.color,
    required this.backgroundColor,
    required this.icon,
  });

  final String level;
  final String title;
  final String message;
  final Color color;
  final Color backgroundColor;
  final IconData icon;
}

class _VitalStatus {
  const _VitalStatus(this.label, this.color);

  final String label;
  final Color color;
}

class _Recommendation {
  const _Recommendation(this.title, this.desc, this.icon);

  final String title;
  final String desc;
  final IconData icon;
}

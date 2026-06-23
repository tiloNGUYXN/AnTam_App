import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:ungdung_antam/core/services/firebase_data_service.dart';
import 'package:ungdung_antam/core/services/health_gov_advice_service.dart';
import 'package:ungdung_antam/core/services/notification_service.dart';
import 'package:ungdung_antam/data/models/health_advice.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  bool _isLoading = true;
  bool _isAdviceLoading = true;
  String? _deviceId;
  String? _adviceError;
  Timer? _minuteTimer;
  int _minuteTick = 0;
  HealthAdvice _currentAdvice = HealthAdvice.fallbackList.first;
  final HealthGovAdviceService _healthGovAdviceService =
      HealthGovAdviceService();

  // --- Bảng màu chuẩn theo Design System của App ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);

  @override
  void initState() {
    super.initState();
    _initDeviceId();
    _loadHealthAdvice();
    _startMinuteTicker();
  }

  @override
  void dispose() {
    _minuteTimer?.cancel();
    super.dispose();
  }

  void _startMinuteTicker() {
    _minuteTimer?.cancel();
    _minuteTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _minuteTick++);
    });
  }

  Future<void> _initDeviceId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data() ?? {};
      final savedDeviceId = (data['device_id'] ?? '').toString();
      _deviceId = savedDeviceId.isNotEmpty
          ? _normalizeDeviceId(savedDeviceId)
          : _normalizeDeviceId(user.uid);
      if (savedDeviceId.isEmpty) {
        await doc.reference.set({
          'device_id': _deviceId,
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint("Lỗi tải thiết bị lịch thuốc: $e");
      _deviceId = _normalizeDeviceId(user.uid);
    } finally {
      final deviceId = _deviceId;
      if (deviceId != null) {
        try {
          await NotificationService.syncElderRemindersFromFirestore(deviceId);
        } catch (e) {
          debugPrint("Lỗi đồng bộ thông báo thuốc: $e");
        }
      }
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadHealthAdvice({bool forceRefresh = false}) async {
    if (mounted) {
      setState(() {
        _isAdviceLoading = true;
        _adviceError = null;
      });
    }

    try {
      final advice = await _healthGovAdviceService.nextAdvice(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() => _currentAdvice = advice);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _currentAdvice = HealthAdvice.fallbackList.first;
        _adviceError = 'Không tải được dữ liệu Health.gov';
      });
      debugPrint('Lỗi tải lời khuyên Health.gov: $e');
    } finally {
      if (mounted) {
        setState(() => _isAdviceLoading = false);
      }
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
        backgroundColor: kSurface.withValues(alpha: 0.95),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: const Text(
          "Lịch Uống Thuốc",
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w900,
            color: kPrimary,
            fontSize: 24,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _buildScheduleContent(),
    );
  }

  // --- GIAO DIỆN KHI CHƯA CÓ THUỐC NÀO TRÊN FIRESTORE ---
  Widget _buildEmptyState({String? message}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: kSecondaryContainer.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_busy_rounded,
              size: 64,
              color: kSecondary,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            "Chưa có lịch uống thuốc",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              message ??
                  "Hôm nay ông bà chưa có lịch uống thuốc nào. Hãy vào màn hình Quét Thuốc để thêm nhé!",
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black54,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- GIAO DIỆN DANH SÁCH THUỐC ĐÃ LƯU ---
  Widget _buildScheduleContent() {
    return RefreshIndicator(
      color: kPrimary,
      onRefresh: () async {
        await _initDeviceId();
        await _loadHealthAdvice(forceRefresh: true);
      },
      child: ListView(
        padding: const EdgeInsets.only(
          top: 16,
          bottom: 100,
          left: 24,
          right: 24,
        ),
        children: [
          _buildHealthAdviceCard(),
          const SizedBox(height: 16),
          _buildDueMedicationBanner(),
          const SizedBox(height: 20),
          _buildMedicationList(),
          const SizedBox(height: 12),
          _buildAppointmentSection(),
        ],
      ),
    );
  }

  Widget _buildMedicationList() {
    final deviceId = _deviceId;
    if (deviceId == null) {
      return _buildEmptyState(
        message: 'Chưa xác định được thiết bị cha mẹ để tải lịch thuốc.',
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('medications')
          .where('device_id', isEqualTo: deviceId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator(color: kPrimary)),
          );
        }
        if (snapshot.hasError) {
          return _buildEmptyState(
            message: 'Không tải được lịch thuốc: ${snapshot.error}',
          );
        }

        final medicines = [...snapshot.data?.docs ?? []];
        medicines.sort(
          (a, b) => _readMedicationTime(
            a.data(),
          ).compareTo(_readMedicationTime(b.data())),
        );

        if (medicines.isEmpty) return _buildEmptyState();

        return Column(
          children: medicines
              .cast<QueryDocumentSnapshot<Map<String, dynamic>>>()
              .map<Widget>(_buildMedicineCard)
              .toList(),
        );
      },
    );
  }

  Widget _buildDueMedicationBanner() {
    final deviceId = _deviceId;
    if (deviceId == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      key: ValueKey(_minuteTick),
      stream: FirebaseFirestore.instance
          .collection('medications')
          .where('device_id', isEqualTo: deviceId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.hasError) {
          return const SizedBox.shrink();
        }

        final now = DateTime.now();
        final nowMinutes = now.hour * 60 + now.minute;
        final dueDocs =
            snapshot.data!.docs.where((doc) {
              final data = doc.data();
              final scheduleMinutes = _readMedicationTime(data);
              if (scheduleMinutes > nowMinutes) return false;
              return !_isMedicationTakenToday(data);
            }).toList()..sort(
              (a, b) => _readMedicationTime(
                b.data(),
              ).compareTo(_readMedicationTime(a.data())),
            );

        if (dueDocs.isEmpty) return const SizedBox.shrink();

        final first = dueDocs.first;
        final data = first.data();
        final name = (data['pill_name'] ?? data['name'] ?? 'Thuốc').toString();
        final dose = (data['dose'] ?? '').toString();
        final time = (data['time'] ?? '--:--').toString();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFFF9800), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.orange.withValues(alpha: 0.12),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFDBB5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: Color(0xFFB45309),
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dueDocs.length == 1
                              ? 'Đến giờ uống thuốc'
                              : 'Có ${dueDocs.length} cữ thuốc cần xác nhận',
                          style: const TextStyle(
                            color: Color(0xFF8A3B00),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$time • $name${dose.isEmpty ? '' : ' - $dose'}',
                          style: const TextStyle(
                            color: kPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Bấm xác nhận để người thân thấy trạng thái ngay.',
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00A63E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _confirmMedicationTaken(first),
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text(
                    'Xác nhận đã uống',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppointmentSection() {
    final deviceId = _deviceId;
    if (deviceId == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const Text(
          'Lịch khám bệnh',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: kPrimary,
          ),
        ),
        const SizedBox(height: 14),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('appointments')
              .where('device_id', isEqualTo: deviceId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: CircularProgressIndicator(color: kPrimary),
                ),
              );
            }
            if (snapshot.hasError) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: kSurfaceContainerLowest,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.red.shade100),
                ),
                child: Text(
                  'Không tải được lịch khám: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final appointments = [...snapshot.data?.docs ?? []];
            appointments.sort((a, b) {
              final aDate =
                  _readDate(a.data()['appointment_at']) ??
                  DateTime.fromMillisecondsSinceEpoch(0);
              final bDate =
                  _readDate(b.data()['appointment_at']) ??
                  DateTime.fromMillisecondsSinceEpoch(0);
              return aDate.compareTo(bDate);
            });

            final upcoming = appointments.where((doc) {
              final status = (doc.data()['status'] ?? 'upcoming').toString();
              final date = _readDate(doc.data()['appointment_at']);
              return status != 'cancelled' &&
                  date != null &&
                  date.isAfter(
                    DateTime.now().subtract(const Duration(days: 1)),
                  );
            }).toList();

            if (upcoming.isEmpty) {
              return _buildAppointmentEmptyState();
            }

            return Column(
              children: upcoming
                  .map((doc) => _buildAppointmentCard(doc.data()))
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAppointmentEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: const Row(
        children: [
          Icon(Icons.event_available_rounded, color: kPrimary, size: 34),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Chưa có lịch khám sắp tới.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentCard(Map<String, dynamic> data) {
    final title = (data['title'] ?? 'Lịch khám').toString();
    final location = (data['location'] ?? 'Chưa có địa điểm').toString();
    final notes = (data['notes'] ?? '').toString();
    final date = _readDate(data['appointment_at']);
    final dateText = date == null
        ? 'Đang cập nhật'
        : DateFormat('HH:mm - dd/MM/yyyy').format(date);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFFFB59E).withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0xFFFFDBD0),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_hospital_rounded,
              color: Color(0xFF842500),
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: kPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dateText,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF842500),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  location,
                  style: const TextStyle(fontSize: 15, color: Colors.black87),
                ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    notes,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthAdviceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F6FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF0B7DB8), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  '👨‍⚕️ LỜI KHUYÊN TỪ HEALTH.GOV',
                  style: TextStyle(
                    color: Colors.blue.shade800,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _isAdviceLoading ? null : () => _loadHealthAdvice(),
                icon: _isAdviceLoading
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.blue.shade700,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Đổi lời khuyên khác'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.blue.shade800,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildAdviceChip(_currentAdvice.category),
              _buildAdviceChip('Người cao tuổi'),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _isAdviceLoading
                ? 'Đang lấy lời khuyên mới từ Health.gov...'
                : _currentAdvice.message,
            style: const TextStyle(
              fontSize: 17,
              height: 1.45,
              fontStyle: FontStyle.italic,
              color: Color(0xFF1F2937),
            ),
          ),
          if (_adviceError != null) ...[
            const SizedBox(height: 10),
            Text(
              'Đang dùng dữ liệu dự phòng. $_adviceError.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.orange.shade900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Nguồn: MyHealthfinder API v4 - ${_currentAdvice.title}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.blueGrey.shade600,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdviceChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: kPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildMedicineCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final med = doc.data();
    final String timeStr = (med['time'] ?? "--:--").toString();
    final String name = (med['pill_name'] ?? med['name'] ?? "Thuốc chưa rõ")
        .toString();
    final String dose = (med['dose'] ?? "1 viên").toString();
    final String note = (med['note'] ?? "").toString();
    final frequency = (med['frequency'] ?? '').toString().toLowerCase();
    final lastTakenAt = _readDate(med['last_taken_at']);
    final isTakenToday =
        med['is_taken'] == true &&
        lastTakenAt != null &&
        _isSameDay(lastTakenAt, DateTime.now());
    final bool isDaily =
        med['is_daily'] == true ||
        med['isDaily'] == 1 ||
        frequency.contains('hàng ngày');

    return Dismissible(
      key: Key(doc.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(24),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.red,
          size: 32,
        ),
      ),
      onDismissed: (direction) => _deleteMedicine(doc.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: kSurfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cột Giờ uống
            Container(
              width: 80,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: kPrimary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.access_time_filled_rounded,
                    color: kPrimary,
                    size: 20,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    timeStr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: kPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Cột Thông tin
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Label Liều lượng
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kSecondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          dose,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: kOnSecondaryContainer,
                          ),
                        ),
                      ),
                      if (isDaily) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "Hàng ngày",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ),
                      ],
                      if (isTakenToday) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6F4EA),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "Đã uống",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00A63E),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Lưu ý từ AI (Nếu có)
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            note,
                            style: TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: Colors.grey.shade600,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isTakenToday
                            ? Colors.grey.shade400
                            : const Color(0xFF00A63E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: isTakenToday
                          ? null
                          : () => _confirmMedicationTaken(doc),
                      icon: Icon(
                        isTakenToday
                            ? Icons.done_all_rounded
                            : Icons.check_circle_rounded,
                      ),
                      label: Text(
                        isTakenToday ? 'Đã uống hôm nay' : 'Xác nhận đã uống',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isMedicationTakenToday(Map<String, dynamic> data) {
    final lastTakenAt = _readDate(data['last_taken_at']);
    return data['is_taken'] == true &&
        lastTakenAt != null &&
        _isSameDay(lastTakenAt, DateTime.now());
  }

  int _readMedicationTime(Map<String, dynamic> data) {
    final raw = (data['time'] ?? '').toString().trim();
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})',
    ).firstMatch(raw.replaceAll(RegExp(r'\s+'), ''));
    if (match == null) return 24 * 60;
    final hour = int.tryParse(match.group(1)!) ?? 24;
    final minute = int.tryParse(match.group(2)!) ?? 0;
    return hour * 60 + minute;
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim().toUpperCase();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-$seed';
  }

  Future<void> _deleteMedicine(String docId) async {
    await FirebaseFirestore.instance
        .collection('medications')
        .doc(docId)
        .delete();
    if (!mounted) return;
    _showSnack('Đã xóa lịch nhắc uống thuốc!');
  }

  Future<void> _confirmMedicationTaken(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnack('Vui lòng đăng nhập để xác nhận.');
      return;
    }

    final med = doc.data();
    final deviceId = _deviceId ?? _normalizeDeviceId(user.uid);
    final name = (med['pill_name'] ?? med['name'] ?? 'Thuốc').toString();
    final dose = (med['dose'] ?? '').toString();
    final note = (med['note'] ?? '').toString();
    final time = (med['time'] ?? '').toString();

    await FirebaseProvider().logMedicationIntake(
      deviceId: deviceId,
      pillName: name,
      dose: dose,
      status: 'taken',
      note: note.isEmpty ? 'Xác nhận lúc $time từ lịch thuốc hôm nay' : note,
    );
    await doc.reference.set({
      'is_taken': true,
      'last_taken_at': FieldValue.serverTimestamp(),
      'last_taken_by': user.uid,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (!mounted) return;
    _showSnack('Đã xác nhận uống $name.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

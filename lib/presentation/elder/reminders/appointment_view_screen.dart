import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:ungdung_antam/core/services/notification_service.dart';

class ElderScheduleScreen extends StatefulWidget {
  const ElderScheduleScreen({super.key});

  @override
  State<ElderScheduleScreen> createState() => _ElderScheduleScreenState();
}

class _ElderScheduleScreenState extends State<ElderScheduleScreen> {
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSurface = Color(0xFFFFFFFF);
  static const Color kWarningBg = Color(0xFFFFF3E0);
  static const Color kWarning = Color(0xFFB45309);

  String? _deviceId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDeviceId();
  }

  Future<void> _loadDeviceId() async {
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
      final deviceId = _normalizeDeviceId(
        (data['device_id'] ?? user.uid).toString(),
      );
      if ((data['device_id'] ?? '').toString().isEmpty) {
        await doc.reference.set({
          'device_id': deviceId,
        }, SetOptions(merge: true));
      }
      await NotificationService.syncElderRemindersFromFirestore(deviceId);
      if (!mounted) return;
      setState(() {
        _deviceId = deviceId;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Lỗi tải lịch khám: $e');
      if (!mounted) return;
      setState(() {
        _deviceId = _normalizeDeviceId(user.uid);
        _isLoading = false;
      });
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _appointmentsStream() {
    final deviceId = _deviceId;
    if (deviceId == null) return null;
    return FirebaseFirestore.instance
        .collection('appointments')
        .where('device_id', isEqualTo: deviceId)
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
      appBar: AppBar(
        backgroundColor: kBackground,
        elevation: 0,
        iconTheme: const IconThemeData(color: kPrimary),
        title: const Text(
          'Lịch khám bệnh',
          style: TextStyle(color: kPrimary, fontWeight: FontWeight.w900),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _deviceId == null
          ? const Center(child: Text('Chưa xác định được thiết bị.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _appointmentsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: kPrimary),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Không tải được lịch khám: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final appointments = [...snapshot.data?.docs ?? []]
                  ..sort((a, b) {
                    final aDate =
                        _readDate(a.data()['appointment_at']) ??
                        DateTime.fromMillisecondsSinceEpoch(0);
                    final bDate =
                        _readDate(b.data()['appointment_at']) ??
                        DateTime.fromMillisecondsSinceEpoch(0);
                    return aDate.compareTo(bDate);
                  });

                final upcoming = appointments.where((doc) {
                  final data = doc.data();
                  final status = (data['status'] ?? 'upcoming').toString();
                  final date = _readDate(data['appointment_at']);
                  return status != 'cancelled' &&
                      date != null &&
                      date.isAfter(
                        DateTime.now().subtract(const Duration(days: 1)),
                      );
                }).toList();

                if (upcoming.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                  children: [
                    _buildNextAppointmentBanner(upcoming.first.data()),
                    const SizedBox(height: 22),
                    const Text(
                      'Tất cả lịch sắp tới',
                      style: TextStyle(
                        color: kPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...upcoming.map((doc) => _buildAppointmentCard(doc)),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildNextAppointmentBanner(Map<String, dynamic> data) {
    final date = _readDate(data['appointment_at']);
    final title = (data['title'] ?? 'Lịch khám').toString();
    final location = (data['location'] ?? 'Chưa có địa điểm').toString();
    final dateText = date == null
        ? 'Đang cập nhật'
        : DateFormat('HH:mm - dd/MM/yyyy').format(date);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: kWarningBg,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFFFB74D)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0xFFFFDBB5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_hospital_rounded,
              color: kWarning,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lịch khám gần nhất',
                  style: TextStyle(
                    color: kWarning,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    color: kPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  dateText,
                  style: const TextStyle(
                    color: Color(0xFF842500),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(location, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final title = (data['title'] ?? 'Lịch khám').toString();
    final location = (data['location'] ?? 'Chưa có địa điểm').toString();
    final notes = (data['notes'] ?? '').toString();
    final date = _readDate(data['appointment_at']);
    final dateText = date == null
        ? 'Đang cập nhật'
        : DateFormat('HH:mm - dd/MM/yyyy').format(date);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.event_available_rounded, color: kPrimary, size: 34),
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
                Text(dateText, style: const TextStyle(fontSize: 15)),
                const SizedBox(height: 4),
                Text(location, style: const TextStyle(color: Colors.black87)),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    notes,
                    style: const TextStyle(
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

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Text(
          'Chưa có lịch khám sắp tới. Người thân có thể tạo lịch khám từ ứng dụng người con.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, color: Colors.black54),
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

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim().toUpperCase();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-$seed';
  }
}

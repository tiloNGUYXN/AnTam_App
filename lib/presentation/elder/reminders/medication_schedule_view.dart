import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:ungdung_antam/core/services/database_service.dart';
import 'package:ungdung_antam/core/services/firebase_data_service.dart';
import 'package:ungdung_antam/core/services/health_gov_advice_service.dart';
import 'package:ungdung_antam/data/models/health_advice.dart';
// import '../../services/notification_service.dart'; // Bỏ comment nếu bạn có hàm hủy báo thức

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  List<Map<String, dynamic>> _medicines = [];
  bool _isLoading = true;
  bool _isAdviceLoading = true;
  String? _deviceId;
  String? _adviceError;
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
    _loadDeviceId();
    _loadMedicines(); // Gọi dữ liệu ngay khi mở màn hình
    _loadHealthAdvice();
  }

  void _loadDeviceId() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _deviceId = 'AT-${user.uid.substring(0, 6).toUpperCase()}';
  }

  // --- HÀM LẤY DỮ LIỆU TỪ SQLITE ---
  Future<void> _loadMedicines() async {
    setState(() => _isLoading = true);
    try {
      final data = await DBService.getMedicines();
      setState(() {
        _medicines = data;
      });
    } catch (e) {
      debugPrint("Lỗi tải dữ liệu thuốc: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- HÀM XÓA DỮ LIỆU ---
  Future<void> _deleteMedicine(int id) async {
    await DBService.deleteMedicine(id);
    // await NotificationService.cancelNotification(id); // Hủy luôn chuông báo thức nếu có
    _loadMedicines(); // Tải lại danh sách

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Đã xóa lịch nhắc uống thuốc!")),
    );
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

  // --- GIAO DIỆN KHI CHƯA CÓ THUỐC NÀO TRONG DB ---
  Widget _buildEmptyState() {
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
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              "Hôm nay ông bà chưa có lịch uống thuốc nào. Hãy vào màn hình Quét Thuốc để thêm nhé!",
              textAlign: TextAlign.center,
              style: TextStyle(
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
        await _loadMedicines();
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
          const SizedBox(height: 20),
          if (_medicines.isEmpty)
            _buildEmptyState()
          else
            ..._medicines.map(_buildMedicineCard),
          const SizedBox(height: 12),
          _buildAppointmentSection(),
        ],
      ),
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
              final date = _readDate(doc.data()['appointment_at']);
              return date != null &&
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

  Widget _buildMedicineCard(Map<String, dynamic> med) {
    // med['time'] thường lưu dạng "08:00 AM" hoặc "20:00" tùy cấu hình của bạn
    final String timeStr = med['time'] ?? "--:--";
    final String name = med['name'] ?? "Thuốc chưa rõ";
    final String dose = med['dose'] ?? "1 viên";
    final String note = med['note'] ?? "";
    final bool isDaily = (med['isDaily'] == 1); // Trạng thái nhắc nhở hàng ngày
    final int id = med['id'];

    return Dismissible(
      key: Key(id.toString()),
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
      onDismissed: (direction) => _deleteMedicine(id), // Gọi hàm xóa khi vuốt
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
                        backgroundColor: const Color(0xFF00A63E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => _confirmMedicationTaken(med),
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text(
                        'Xác nhận đã uống',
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

  Future<void> _confirmMedicationTaken(Map<String, dynamic> med) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnack('Vui lòng đăng nhập để xác nhận.');
      return;
    }

    final deviceId = 'AT-${user.uid.substring(0, 6).toUpperCase()}';
    final name = (med['name'] ?? 'Thuốc').toString();
    final dose = (med['dose'] ?? '').toString();
    final note = (med['note'] ?? '').toString();

    await FirebaseProvider().logMedicationIntake(
      deviceId: deviceId,
      pillName: name,
      dose: dose,
      status: 'taken',
      note: note.isEmpty ? 'Xác nhận từ lịch thuốc hôm nay' : note,
    );

    if (!mounted) return;
    _showSnack('Đã xác nhận uống $name.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

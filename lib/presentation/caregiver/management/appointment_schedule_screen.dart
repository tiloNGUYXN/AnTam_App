import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart'; // Để format ngày tháng
import 'package:ungdung_antam/core/services/notification_service.dart';

class AppointmentSetupScreen extends StatefulWidget {
  const AppointmentSetupScreen({super.key});

  @override
  State<AppointmentSetupScreen> createState() => _AppointmentSetupScreenState();
}

class _AppointmentSetupScreenState extends State<AppointmentSetupScreen> {
  // --- BẢNG MÀU CHUẨN TỪ HTML ---
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);
  static const Color kOutline = Color(0xFF727780);

  // --- BIẾN TRẠNG THÁI ---
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isReminderEnabled = true;

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Hàm chọn Ngày
  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: kPrimary,
              onPrimary: Colors.white,
              onSurface: kOnSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  // Hàm chọn Giờ
  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: kPrimary,
              onPrimary: Colors.white,
              onSurface: kOnSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedTime) {
      setState(() => _selectedTime = picked);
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: 120,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeroContext(),
            const SizedBox(height: 32),
            _buildForm(),
          ],
        ),
      ),
      // Nút Lưu cố định ở đáy (Kèm hiệu ứng mờ kính BackdropFilter)
      bottomNavigationBar: _buildBottomAction(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: kBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 80,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            color: kPrimary,
            size: 28,
          ),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        "Thiết lập Lịch hẹn",
        style: TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.bold,
          fontSize: 24,
          color: kPrimary,
          letterSpacing: -0.5,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert_rounded, color: kPrimary),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildHeroContext() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    'https://i.pravatar.cc/150?img=5',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  bottom: -4,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: kSecondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: kOnSecondaryContainer,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Bà Nguyễn Thị An",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: kOnSurface,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Tạo lịch chăm sóc định kỳ cho Mẹ",
                  style: TextStyle(fontSize: 14, color: kOnSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. TIÊU ĐỀ
        _buildInputLabel("TIÊU ĐỀ LỊCH HẸN"),
        _buildTextField(
          controller: _titleController,
          hintText: "Ví dụ: Tái khám tim mạch",
          icon: Icons.edit_note_rounded,
        ),
        const SizedBox(height: 24),

        // 2. NGÀY VÀ GIỜ
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_buildInputLabel("NGÀY HẸN"), _buildDatePicker()],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_buildInputLabel("GIỜ HẸN"), _buildTimePicker()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 3. ĐỊA ĐIỂM + MAP
        _buildInputLabel("ĐỊA ĐIỂM"),
        Container(
          decoration: BoxDecoration(
            color: kSurfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              _buildTextField(
                controller: _locationController,
                hintText: "Bệnh viện Tâm Anh",
                icon: Icons.location_on_rounded,
                hasBackground: false,
              ),
              Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                  image: const DecorationImage(
                    image: NetworkImage(
                      'https://picsum.photos/seed/map/600/300',
                    ), // Thay bằng ảnh map tĩnh hoặc Google Map sau
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.grey,
                      BlendMode.saturation,
                    ),
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: kPrimaryContainer,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: kPrimary.withValues(alpha: 0.3),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // 4. GHI CHÚ
        _buildInputLabel("GHI CHÚ THÊM (TÙY CHỌN)"),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          decoration: BoxDecoration(
            color: kSurfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: TextField(
            controller: _notesController,
            maxLines: 3,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: kOnSurface,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText:
                  "Nhắc mẹ mang theo sổ khám bệnh cũ và kết quả xét nghiệm máu...",
              hintStyle: TextStyle(
                color: kOutline.withValues(alpha: 0.5),
                fontWeight: FontWeight.normal,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // 5. NHẮC NHỞ TỰ ĐỘNG
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: kSecondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: kSecondary,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Nhắc nhở tự động",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: kOnSurface,
                      ),
                    ),
                    Text(
                      "Thông báo trước 2 giờ & 24 giờ",
                      style: TextStyle(
                        fontSize: 12,
                        color: kOnSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _isReminderEnabled,
                activeThumbColor: kPrimary,
                onChanged: (val) => setState(() => _isReminderEnabled = val),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          color: kPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 13,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool hasBackground = true,
  }) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: hasBackground ? kSurfaceContainerLowest : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 18,
                color: kOnSurface,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hintText,
                hintStyle: TextStyle(
                  color: kOutline.withValues(alpha: 0.5),
                  fontWeight: FontWeight.normal,
                ),
              ),
            ),
          ),
          Icon(icon, color: kOutline),
        ],
      ),
    );
  }

  Widget _buildDatePicker() {
    final String dateText = _selectedDate == null
        ? "Chọn ngày"
        : DateFormat('dd ThMM, yyyy', 'vi').format(_selectedDate!);
    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: kSurfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              dateText,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: _selectedDate == null
                    ? kOutline.withValues(alpha: 0.5)
                    : kOnSurface,
              ),
            ),
            const Icon(Icons.calendar_today_rounded, color: kOutline),
          ],
        ),
      ),
    );
  }

  Widget _buildTimePicker() {
    final String timeText = _selectedTime == null
        ? "Chọn giờ"
        : _selectedTime!.format(context);
    return InkWell(
      onTap: _pickTime,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: kSurfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              timeText,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: _selectedTime == null
                    ? kOutline.withValues(alpha: 0.5)
                    : kOnSurface,
              ),
            ),
            const Icon(Icons.schedule_rounded, color: kOutline),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomAction() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            border: Border(
              top: BorderSide(color: kOutline.withValues(alpha: 0.1)),
            ),
          ),
          child: SafeArea(
            child: Container(
              height: 64,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kPrimary, kPrimaryContainer],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: kPrimary.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: () {
                  _saveAppointment();
                },
                icon: const Icon(
                  Icons.event_available_rounded,
                  color: Colors.white,
                  size: 24,
                ),
                label: const Text(
                  "Lưu lịch hẹn",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveAppointment() async {
    final title = _titleController.text.trim();
    final location = _locationController.text.trim();
    final notes = _notesController.text.trim();

    if (title.isEmpty) {
      _showMessage('Vui lòng nhập tiêu đề lịch hẹn.');
      return;
    }
    if (_selectedDate == null || _selectedTime == null) {
      _showMessage('Vui lòng chọn ngày và giờ hẹn.');
      return;
    }

    final deviceId = await _resolveTargetDeviceId();
    if (deviceId == null) {
      _showMessage('Chưa liên kết người cao tuổi để tạo lịch khám.');
      return;
    }

    final appointmentTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
    final notificationBaseId =
        appointmentTime.millisecondsSinceEpoch % 2000000000;

    try {
      final shouldScheduleLocal = await _isCurrentUserElder();
      await FirebaseFirestore.instance.collection('appointments').add({
        'device_id': deviceId,
        'title': title,
        'location': location,
        'notes': notes,
        'appointment_at': Timestamp.fromDate(appointmentTime),
        'reminder_enabled': _isReminderEnabled,
        'status': 'upcoming',
        'created_at': FieldValue.serverTimestamp(),
        'created_by': FirebaseAuth.instance.currentUser?.uid,
      });

      if (_isReminderEnabled && shouldScheduleLocal) {
        await NotificationService.scheduleAppointmentNotification(
          id: notificationBaseId,
          title: title,
          appointmentTime: appointmentTime,
          before: const Duration(hours: 24),
          location: location,
        );
        await NotificationService.scheduleAppointmentNotification(
          id: notificationBaseId + 1,
          title: title,
          appointmentTime: appointmentTime,
          before: const Duration(hours: 2),
          location: location,
        );
      }

      if (!mounted) return;
      _showMessage('Đã lưu lịch khám và tạo nhắc nhở.');
      Navigator.pop(context);
    } catch (e) {
      _showMessage('Lỗi lưu lịch khám: $e');
    }
  }

  Future<String?> _resolveTargetDeviceId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data() ?? {};
    final role = (data['role'] ?? '').toString();
    if (role == 'elder') {
      final deviceId = _normalizeDeviceId(
        (data['device_id'] ?? user.uid).toString(),
      );
      if ((data['device_id'] ?? '').toString().isEmpty) {
        await doc.reference.set({
          'device_id': deviceId,
        }, SetOptions(merge: true));
      }
      return deviceId;
    }

    final linked = data['linked_elders'] as List?;
    if (linked != null && linked.isNotEmpty) {
      return _normalizeDeviceId(linked.first.toString());
    }
    final linkedUids = data['linked_elder_uids'] as List?;
    if (linkedUids != null && linkedUids.isNotEmpty) {
      final elderUid = linkedUids.first.toString();
      final elderDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(elderUid)
          .get();
      final elderData = elderDoc.data() ?? {};
      return _normalizeDeviceId(
        (elderData['device_id'] ?? elderUid).toString(),
      );
    }
    return null;
  }

  Future<bool> _isCurrentUserElder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    return (doc.data()?['role'] ?? '').toString().toLowerCase() == 'elder';
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim().toUpperCase();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-$seed';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

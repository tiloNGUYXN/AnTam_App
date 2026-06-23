import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ungdung_antam/core/services/database_service.dart';
import 'package:ungdung_antam/core/services/notification_service.dart';

class AddMedicineScreen extends StatefulWidget {
  // --- NHẬN DỮ LIỆU TỪ MÀN HÌNH AI CAMERA ---
  final String initialName;
  final String initialDosage;
  final List<String> initialFrequency;
  final String initialNote;

  const AddMedicineScreen({
    super.key,
    this.initialName = '',
    this.initialDosage = '',
    this.initialFrequency = const [],
    this.initialNote = '',
  });

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  // --- Controllers & State ---
  late TextEditingController _nameController;
  late TextEditingController _doseController;
  late TextEditingController _noteController; // Thêm controller cho phần Lưu ý
  String _frequency = 'Hàng ngày';

  // Danh sách giờ uống thuốc
  List<TimeOfDay> _selectedTimes = [];

  bool _highVolume = true;
  bool _notifyChild = false;

  // --- Theme Colors ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kOutlineVariant = Color(0xFFC1C7D0);

  // Màu mảng Cài đặt Cha mẹ
  static const Color kTertiary = Color(0xFF8E2900);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kPrimaryFixed = Color(0xFFCFE4FF);

  @override
  void initState() {
    super.initState();
    // 1. Tự động điền dữ liệu từ AI Llama-3 vào Form
    _nameController = TextEditingController(text: widget.initialName);
    _doseController = TextEditingController(text: widget.initialDosage);
    _noteController = TextEditingController(text: widget.initialNote);

    // 2. Chuyển đổi "Sáng, Trưa, Chiều, Tối" từ AI thành giờ thực tế
    if (widget.initialFrequency.isNotEmpty) {
      for (String freq in widget.initialFrequency) {
        if (freq.toLowerCase().contains('sáng')) {
          _selectedTimes.add(const TimeOfDay(hour: 8, minute: 0));
        }
        if (freq.toLowerCase().contains('trưa')) {
          _selectedTimes.add(const TimeOfDay(hour: 12, minute: 0));
        }
        if (freq.toLowerCase().contains('chiều')) {
          _selectedTimes.add(const TimeOfDay(hour: 17, minute: 0));
        }
        if (freq.toLowerCase().contains('tối')) {
          _selectedTimes.add(const TimeOfDay(hour: 20, minute: 0));
        }
      }
    } else {
      // Mặc định nếu AI không nhận diện được giờ
      _selectedTimes = [
        const TimeOfDay(hour: 8, minute: 0),
        const TimeOfDay(hour: 20, minute: 0),
      ];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    _noteController.dispose();
    super.dispose();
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: kPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Thêm Lịch Uống Thuốc",
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.bold,
            color: kPrimary,
            fontSize: 20,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://lh3.googleusercontent.com/aida-public/AB6AXuA58itqiN6T_MpwUm8_IlJSoMc-IWMP5BAH7HaYDhi6lPDYfdSkSkGQ5W_gKaCjv0vNYam5_Jbnm0K68woAs2zjnXq1GdZ20kFPZ1XEWbFgzoycOMGIJexitx1mjY5Iyzs4ZqG-YqrgThVoX8kq1T6IH-h2Wm0hwi3bTcFoqXiletZF6CIMnboBxtEMITPZQ_e3tVEqu7V5JSVyNBtGEiD2jGnzALVseik8_VJBln3rqCfpUemldKB8RmkEUlVfsW_LZlf-snJ0qf8',
                ),
                fit: BoxFit.cover,
              ),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 4),
              ],
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          children: [
            _buildHeroImage(),
            const SizedBox(height: 24),
            _buildMedicineInfoCard(),
            const SizedBox(height: 24),
            _buildTimePickerCard(),
            const SizedBox(height: 24),
            _buildParentControlsSection(),
            const SizedBox(height: 32),
            _buildSaveButton(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildHeroImage() {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        image: const DecorationImage(
          image: NetworkImage(
            'https://lh3.googleusercontent.com/aida-public/AB6AXuCOm2OpVoH-k-7lAMFLmqsd1W9V76QYc5fFn6B_UaJqd-n51uLEWyK62eASUh5B5nhv1xKa4fwjv1dbF9NOrZt9P-a7Wgbo--wpOrro4y4nmKIlmr6INv0s5Exuk0fMLRVsN1KwLT-rf24zNav_7TKuGASLi_0_rlyTAcCxA9Iboy90FKsHJM7DtSZ8atcYjuw4T7no848NmRbW2kfTmxZXm5xB2mV-FY31sWIUO6KLihKAaazGhzx-59FhBNuOAfUyCUGBsRmuwlg',
          ),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [kPrimary.withValues(alpha: 0.8), Colors.transparent],
          ),
        ),
        padding: const EdgeInsets.all(24),
        alignment: Alignment.bottomLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Chăm sóc người thân",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            const Text(
              "Tạo nhắc nhở mới",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicineInfoCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.medication, color: kPrimary),
              SizedBox(width: 12),
              Text(
                "Thông tin thuốc",
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: kPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildInputField(
            label: "Tên thuốc",
            hint: "Ví dụ: Panadol Extra",
            controller: _nameController,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildInputField(
                  label: "Liều lượng",
                  hint: "1 viên",
                  controller: _doseController,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Tần suất",
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      height: 56,
                      decoration: BoxDecoration(
                        color: kSurfaceContainerLowest,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: kOutlineVariant.withValues(alpha: 0.3),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _frequency,
                          isExpanded: true,
                          icon: Icon(
                            Icons.expand_more,
                            color: kPrimary.withValues(alpha: 0.5),
                          ),
                          items: ['Hàng ngày', 'Cách ngày', 'Hàng tuần']
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    e,
                                    style: const TextStyle(
                                      fontFamily: 'Manrope',
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) => setState(() => _frequency = val!),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Thêm trường Lưu ý y tế (AI truyền vào)
          _buildInputField(
            label: "Lưu ý y tế (Tự động từ AI)",
            hint: "Ví dụ: Uống sau khi ăn",
            controller: _noteController,
          ),
        ],
      ),
    );
  }

  Widget _buildTimePickerCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.schedule, color: kPrimary),
                  SizedBox(width: 12),
                  Text(
                    "Thời gian uống",
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: kPrimary,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () async {
                  TimeOfDay? time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (time != null) setState(() => _selectedTimes.add(time));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8E6DC),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.add, size: 16, color: Color(0xFF121E18)),
                      SizedBox(width: 4),
                      Text(
                        "Thêm giờ",
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF121E18),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _selectedTimes.map((time) {
              String period = time.hour >= 12 ? "Chiều/Tối" : "Sáng";
              return Container(
                padding: const EdgeInsets.only(
                  left: 20,
                  right: 8,
                  top: 12,
                  bottom: 12,
                ),
                decoration: BoxDecoration(
                  color: kSurfaceContainerLowest,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: kPrimary.withValues(alpha: 0.05)),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 2),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      time.format(context),
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: kPrimary,
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      width: 1,
                      height: 24,
                      color: kOutlineVariant.withValues(alpha: 0.3),
                    ),
                    Text(
                      period,
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF54615A),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => setState(() => _selectedTimes.remove(time)),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 20,
                          color: kTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildParentControlsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.family_restroom, color: kTertiary),
            SizedBox(width: 8),
            Text(
              "Cài đặt cho cha mẹ",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: kTertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildSettingCard(
                icon: Icons.volume_up,
                iconBg: kTertiaryFixed,
                iconColor: kTertiary,
                title: "Âm báo lớn",
                subtitle: "Dễ dàng nghe thấy",
                value: _highVolume,
                activeColor: kTertiary,
                onChanged: (val) => setState(() => _highVolume = val),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSettingCard(
                icon: Icons.notifications_active,
                iconBg: kPrimaryFixed,
                iconColor: kPrimary,
                title: "Báo cho con",
                subtitle: "Khi cha mẹ quên",
                value: _notifyChild,
                activeColor: kPrimary,
                onChanged: (val) => setState(() => _notifyChild = val),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSettingCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required Color activeColor,
    required Function(bool) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kOutlineVariant.withValues(alpha: 0.2)),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: iconColor),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: Colors.white,
                activeTrackColor: activeColor,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFE6E8EA),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF191C1E),
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 12,
              color: Color(0xFF41474F),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: const LinearGradient(
              colors: [kPrimary, kPrimaryContainer],
            ),
            boxShadow: [
              BoxShadow(
                color: kPrimary.withValues(alpha: 0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(32),
              ),
            ),
            onPressed: _saveMedicineSchedule,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.save, color: Colors.white),
                SizedBox(width: 12),
                Text(
                  "Lưu lịch uống thuốc",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          "Thông tin sẽ được đồng bộ ngay lập tức với ứng dụng của Con",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: Color(0xFF41474F),
          ),
        ),
      ],
    );
  }

  Future<void> _saveMedicineSchedule() async {
    final medicineName = _nameController.text.trim();
    final dose = _doseController.text.trim();
    final note = _noteController.text.trim(); // Lấy thêm Data Lưu ý

    if (medicineName.isEmpty || dose.isEmpty) {
      _showMessage('Vui lòng nhập đầy đủ tên thuốc và liều lượng.');
      return;
    }

    if (_selectedTimes.isEmpty) {
      _showMessage('Vui lòng chọn ít nhất một giờ uống thuốc.');
      return;
    }

    final timeFormatter = MaterialLocalizations.of(context);
    // Rút gọn ID xuống dưới giới hạn 32-bit (2 tỷ) để chuông báo thức không bị tràn bộ nhớ
    final baseId = (DateTime.now().millisecondsSinceEpoch % 2000000000).toInt();
    final scheduleDaily = _frequency == 'Hàng ngày';

    try {
      final deviceId = await _resolveTargetDeviceId();
      if (deviceId == null) {
        _showMessage('Chưa xác định được thiết bị cha mẹ để đồng bộ.');
        return;
      }
      final scheduleLocalOnThisDevice = await _isCurrentUserElder();

      for (final entry in _selectedTimes.asMap().entries) {
        final time = entry.value;
        final medicineId = baseId + entry.key;
        final timeLabel = _formatTimeForStorage(time);

        // Lưu vào SQLite
        await DBService.insertMedicine({
          'id': medicineId,
          'name': medicineName,
          'dose': dose,
          'time': timeFormatter.formatTimeOfDay(time),
          'isDaily': scheduleDaily ? 1 : 0,
          'loudAlarm': _highVolume ? 1 : 0,
          'notifyChild': _notifyChild ? 1 : 0,
          'note':
              note, // Nếu DB của bạn chưa có cột 'note', cứ tạm truyền vào nhé
        });

        // Dong bo Firestore de nguoi con va cha me cung xem duoc lich.
        final medicationRef = FirebaseFirestore.instance
            .collection('medications')
            .doc();
        await medicationRef.set({
          'device_id': deviceId,
          'pill_name': medicineName,
          'name': medicineName,
          'dose': dose,
          'time': timeLabel,
          'note': note,
          'frequency': _frequency,
          'is_daily': scheduleDaily,
          'is_taken': false,
          'notify_child': _notifyChild,
          'loud_alarm': _highVolume,
          'created_at': FieldValue.serverTimestamp(),
        });

        // Kích hoạt Báo thức Local
        if (scheduleDaily && scheduleLocalOnThisDevice) {
          await NotificationService.scheduleMedicineNotification(
            id: medicineId,
            medicineName: medicineName,
            dose: dose,
            note: note,
            deviceId: deviceId,
            medicationId: medicationRef.id,
            scheduledTime: timeLabel,
            hour: time.hour,
            minute: time.minute,
          );
        }
      }

      if (_notifyChild) {
        await FirebaseFirestore.instance.collection('alerts').add({
          'device_id': deviceId,
          'type': 'medication_reminder_configured',
          'level': 'normal',
          'title': 'Đã tạo lịch uống thuốc',
          'message': 'Đã tạo lịch uống $medicineName cho cha mẹ.',
          'status': 'viewed',
          'isRead': false,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      _showMessage(
        scheduleDaily
            ? 'Đã lưu lịch và tạo báo thức thành công!'
            : 'Đã lưu lịch uống thuốc.',
      );

      _returnToHomeAfterSave();
      // ... code lưu database ở trên ...
    } catch (e) {
      // ĐỔI CHỮ "_" THÀNH CHỮ "e"
      if (!mounted) return;

      // In loi ra terminal de de debug khi demo
      debugPrint("=== LỖI LƯU DỮ LIỆU: $e ===");

      // Hiển thị thẳng mã lỗi lên màn hình thay vì câu báo chung chung
      _showMessage('Lỗi chi tiết: $e');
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

  String _formatTimeForStorage(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _returnToHomeAfterSave() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
      }
    });
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: kPrimary,
            ),
          ),
        ),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: kOutlineVariant.withValues(alpha: 0.8),
              fontFamily: 'Manrope',
            ),
            filled: true,
            fillColor: kSurfaceContainerLowest,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: kOutlineVariant.withValues(alpha: 0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: kOutlineVariant.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: kPrimary, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

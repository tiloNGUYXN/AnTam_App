import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:ungdung_antam/core/services/storage_service.dart';
import 'package:webview_flutter/webview_flutter.dart';

class InputVitalsScreen extends StatefulWidget {
  const InputVitalsScreen({super.key});

  @override
  State<InputVitalsScreen> createState() => _InputVitalsScreenState();
}

class _InputVitalsScreenState extends State<InputVitalsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _systolicController = TextEditingController();
  final _diastolicController = TextEditingController();
  final _heartRateController = TextEditingController();
  final _spo2Controller = TextEditingController();
  final _weightController = TextEditingController();
  final _bloodSugarController = TextEditingController();
  final _deviceNameController = TextEditingController();
  final _symptomNoteController = TextEditingController();
  final _noteController = TextEditingController();
  final _storageService = StorageService();
  final _imagePicker = ImagePicker();

  final List<_VitalsAttachment> _attachments = [];
  final PageController _previewController = PageController(
    viewportFraction: 0.9,
  );

  bool _isSaving = false;
  bool _trackBloodSugar = false;
  bool _hasSymptoms = false;
  String _source = 'Nhập thủ công';
  String _bloodSugarContext = 'Trước ăn';
  String _symptomSeverity = 'Nhẹ';
  DateTime _measuredAt = DateTime.now();

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kGreen = Color(0xFF00A63E);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kCard = Color(0xFFFFFFFF);

  @override
  void dispose() {
    _systolicController.dispose();
    _diastolicController.dispose();
    _heartRateController.dispose();
    _spo2Controller.dispose();
    _weightController.dispose();
    _bloodSugarController.dispose();
    _deviceNameController.dispose();
    _symptomNoteController.dispose();
    _noteController.dispose();
    _previewController.dispose();
    super.dispose();
  }

  Future<void> _saveVitals() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_source == 'Xét nghiệm' && _attachments.isEmpty) {
      _showSnack(
        'Thiếu file',
        'Vui lòng đính kèm ảnh hoặc PDF kết quả xét nghiệm.',
      );
      return;
    }

    if (_hasSymptoms && _symptomSeverity == 'Nặng' && _attachments.isEmpty) {
      _showSnack(
        'Cần minh chứng',
        'Triệu chứng nặng cần đính kèm ít nhất 1 ảnh/PDF kết quả đo.',
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnack('Chưa đăng nhập', 'Vui lòng đăng nhập lại trước khi lưu.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final recordRef = FirebaseFirestore.instance
          .collection('health_metrics')
          .doc();
      final attachments = <Map<String, dynamic>>[];

      for (final attachment in _attachments) {
        final url = await _storageService.uploadHealthRecordAttachment(
          elderId: user.uid,
          recordId: recordRef.id,
          fileName: attachment.name,
          contentType: attachment.contentType,
          file: attachment.path == null ? null : File(attachment.path!),
          bytes: attachment.path == null ? attachment.bytes : null,
        );
        attachment.uploadedUrl = url;
        attachments.add(attachment.toFirestore(url));
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final userData = userDoc.data() ?? {};
      final generatedDeviceId = _normalizeDeviceId(
        (userData['device_id'] ?? user.uid).toString(),
      );
      if ((userData['device_id'] ?? '').toString().isEmpty) {
        await userDoc.reference.set({
          'device_id': generatedDeviceId,
        }, SetOptions(merge: true));
      }
      await recordRef.set({
        'device_id': generatedDeviceId,
        'elder_uid': user.uid,
        'systolic': _toInt(_systolicController.text),
        'diastolic': _toInt(_diastolicController.text),
        'heart_rate': _toInt(_heartRateController.text),
        'spo2': _toInt(_spo2Controller.text),
        'weight': _toDouble(_weightController.text),
        'blood_sugar': _trackBloodSugar
            ? _toDouble(_bloodSugarController.text)
            : null,
        'blood_sugar_context': _trackBloodSugar ? _bloodSugarContext : null,
        'source': _source,
        'device_name': _source == 'Thiết bị đo'
            ? _deviceNameController.text.trim()
            : null,
        'has_symptoms': _hasSymptoms,
        'symptom_severity': _hasSymptoms ? _symptomSeverity : null,
        'symptom_note': _hasSymptoms
            ? _symptomNoteController.text.trim()
            : null,
        'note': _noteController.text.trim(),
        'attachments': attachments,
        'measured_at': Timestamp.fromDate(_measuredAt),
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      _showSnack('Thành công', 'Đã lưu chỉ số sức khỏe và file đính kèm.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnack('Lỗi', 'Chưa thể lưu chỉ số. Vui lòng thử lại.');
      debugPrint('Lỗi lưu chỉ số: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickMeasurementDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _measuredAt,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      helpText: 'Chọn ngày đo',
      cancelText: 'Hủy',
      confirmText: 'Tiếp tục',
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_measuredAt),
      helpText: 'Chọn giờ đo',
      cancelText: 'Hủy',
      confirmText: 'Xong',
    );
    if (time == null || !mounted) return;

    setState(() {
      _measuredAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _pickImagesFromGallery() async {
    final images = await _imagePicker.pickMultiImage(imageQuality: 78);
    if (images.isEmpty || !mounted) return;

    setState(() {
      _attachments.addAll(images.map(_VitalsAttachment.fromXFile));
    });
  }

  Future<void> _captureImage() async {
    final image = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 78,
    );
    if (image == null || !mounted) return;

    setState(() => _attachments.add(_VitalsAttachment.fromXFile(image)));
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result == null || !mounted) return;

    setState(() {
      for (final file in result.files) {
        _attachments.add(_VitalsAttachment.fromPlatformFile(file));
      }
    });
  }

  Future<void> _showUploadOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSheetTile(
              icon: Icons.photo_library_rounded,
              title: 'Chọn nhiều ảnh',
              subtitle: 'JPG, JPEG, PNG từ thư viện',
              onTap: () {
                Navigator.pop(context);
                _pickImagesFromGallery();
              },
            ),
            _buildSheetTile(
              icon: Icons.camera_alt_rounded,
              title: 'Chụp ảnh mới',
              subtitle: 'Chụp kết quả máy đo hoặc phiếu khám',
              onTap: () {
                Navigator.pop(context);
                _captureImage();
              },
            ),
            _buildSheetTile(
              icon: Icons.attach_file_rounded,
              title: 'Chọn ảnh/PDF',
              subtitle: 'Upload nhiều files cùng lúc',
              onTap: () {
                Navigator.pop(context);
                _pickFiles();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectSource() async {
    final value = await _showOptionSheet(
      title: 'Nguồn dữ liệu',
      options: const ['Nhập thủ công', 'Thiết bị đo', 'Xét nghiệm'],
      selected: _source,
    );
    if (value != null) {
      setState(() => _source = value);
    }
  }

  Future<void> _selectBloodSugarContext() async {
    final value = await _showOptionSheet(
      title: 'Thời điểm đo đường huyết',
      options: const ['Trước ăn', 'Sau ăn', 'Trước khi ngủ'],
      selected: _bloodSugarContext,
    );
    if (value != null) {
      setState(() => _bloodSugarContext = value);
    }
  }

  Future<void> _selectSymptomSeverity() async {
    final value = await _showOptionSheet(
      title: 'Mức độ triệu chứng',
      options: const ['Nhẹ', 'Vừa', 'Nặng'],
      selected: _symptomSeverity,
    );
    if (value != null) {
      setState(() => _symptomSeverity = value);
    }
  }

  Future<String?> _showOptionSheet({
    required String title,
    required List<String> options,
    required String selected,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: kPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              ...options.map(
                (option) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    option == selected
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    color: option == selected ? kGreen : Colors.grey,
                  ),
                  title: Text(
                    option,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () => Navigator.pop(context, option),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
      backgroundColor: kSurface,
      appBar: AppBar(
        backgroundColor: kPrimary,
        title: const Text(
          'Ghi Chỉ Số Sức Khỏe',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        foregroundColor: Colors.white,
        toolbarHeight: 76,
      ),
      body: Stack(
        children: [
          Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildDateCard(),
                const SizedBox(height: 16),
                _buildBloodPressureCard(),
                const SizedBox(height: 16),
                _buildVitalsCard(),
                const SizedBox(height: 16),
                _buildCustomCasesCard(),
                const SizedBox(height: 16),
                _buildAttachmentsCard(),
                const SizedBox(height: 16),
                _buildNoteCard(),
              ],
            ),
          ),
          if (_isSaving)
            Container(
              color: Colors.black.withValues(alpha: 0.15),
              child: const Center(
                child: CircularProgressIndicator(color: kGreen),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            height: 64,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveVitals,
              icon: const Icon(Icons.save_rounded, size: 26),
              label: Text(_isSaving ? 'ĐANG LƯU...' : 'LƯU CHỈ SỐ'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kGreen,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Text(
      'Nhập kết quả đo và đính kèm minh chứng nếu có.',
      style: TextStyle(
        color: kPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        height: 1.35,
      ),
    );
  }

  Widget _buildDateCard() {
    return _buildCard(
      title: 'Ngày giờ đo',
      icon: Icons.calendar_month_rounded,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _pickMeasurementDate,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: _fieldBoxDecoration(),
          child: Row(
            children: [
              const Icon(Icons.event_available_rounded, color: kGreen),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  DateFormat('HH:mm - dd/MM/yyyy').format(_measuredAt),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: kPrimary,
                  ),
                ),
              ),
              const Icon(Icons.edit_calendar_rounded, color: kPrimary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBloodPressureCard() {
    return _buildCard(
      title: 'Huyết áp',
      icon: Icons.favorite_rounded,
      accentColor: Colors.red,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: _systolicController,
                  label: 'Tâm thu',
                  suffix: 'mmHg',
                  min: 70,
                  max: 260,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '/',
                  style: TextStyle(fontSize: 34, color: Colors.grey),
                ),
              ),
              Expanded(
                child: _buildNumberField(
                  controller: _diastolicController,
                  label: 'Tâm trương',
                  suffix: 'mmHg',
                  min: 40,
                  max: 160,
                  validator: _diastolicValidator,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          if (_isHighBloodPressure) ...[
            const SizedBox(height: 12),
            _buildWarning(
              'Huyết áp đang cao. Nếu kèm đau ngực, khó thở hoặc chóng mặt, hãy bấm SOS hoặc gọi người thân.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVitalsCard() {
    return _buildCard(
      title: 'Chỉ số cơ bản',
      icon: Icons.monitor_heart_rounded,
      child: Column(
        children: [
          _buildNumberField(
            controller: _heartRateController,
            label: 'Nhịp tim',
            suffix: 'bpm',
            min: 30,
            max: 220,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: _spo2Controller,
                  label: 'SpO2',
                  suffix: '%',
                  min: 50,
                  max: 100,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  controller: _weightController,
                  label: 'Cân nặng',
                  suffix: 'kg',
                  min: 25,
                  max: 180,
                  allowDecimal: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCustomCasesCard() {
    return _buildCard(
      title: 'Tùy chọn nâng cao',
      icon: Icons.tune_rounded,
      child: Column(
        children: [
          _buildSelectTile(
            title: 'Nguồn dữ liệu',
            value: _source,
            icon: Icons.source_rounded,
            onTap: _selectSource,
          ),
          if (_source == 'Thiết bị đo') ...[
            const SizedBox(height: 12),
            _buildTextField(
              controller: _deviceNameController,
              label: 'Tên thiết bị đo',
              hint: 'Ví dụ: Omron HEM-7121',
              validator: (value) {
                if (_source == 'Thiết bị đo' &&
                    (value == null || value.trim().isEmpty)) {
                  return 'Vui lòng nhập tên thiết bị';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 12),
          _buildSwitchTile(
            title: 'Có đo đường huyết',
            subtitle: 'Bật để nhập đường huyết và trạng thái trước/sau ăn',
            value: _trackBloodSugar,
            onChanged: (value) => setState(() => _trackBloodSugar = value),
          ),
          if (_trackBloodSugar) ...[
            const SizedBox(height: 12),
            _buildNumberField(
              controller: _bloodSugarController,
              label: 'Đường huyết',
              suffix: 'mmol/L',
              min: 2,
              max: 35,
              allowDecimal: true,
            ),
            const SizedBox(height: 12),
            _buildSelectTile(
              title: 'Thời điểm đo',
              value: _bloodSugarContext,
              icon: Icons.restaurant_rounded,
              onTap: _selectBloodSugarContext,
            ),
          ],
          const SizedBox(height: 12),
          _buildSwitchTile(
            title: 'Có triệu chứng bất thường',
            subtitle: 'Ví dụ: chóng mặt, đau ngực, khó thở, mệt nhiều',
            value: _hasSymptoms,
            onChanged: (value) => setState(() => _hasSymptoms = value),
          ),
          if (_hasSymptoms) ...[
            const SizedBox(height: 12),
            _buildSelectTile(
              title: 'Mức độ',
              value: _symptomSeverity,
              icon: Icons.priority_high_rounded,
              onTap: _selectSymptomSeverity,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _symptomNoteController,
              label: 'Mô tả triệu chứng',
              hint: 'Mô tả ngắn triệu chứng hiện tại',
              maxLines: 3,
              validator: (value) {
                if (_hasSymptoms &&
                    (value == null || value.trim().length < 5)) {
                  return 'Vui lòng mô tả triệu chứng rõ hơn';
                }
                return null;
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttachmentsCard() {
    return _buildCard(
      title: 'Ảnh/PDF đính kèm',
      icon: Icons.cloud_upload_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: _showUploadOptions,
            icon: const Icon(Icons.add_photo_alternate_rounded),
            label: const Text('Upload ảnh/PDF hoặc chụp ảnh'),
            style: OutlinedButton.styleFrom(
              foregroundColor: kPrimary,
              side: const BorderSide(color: kPrimary, width: 1.4),
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_attachments.isEmpty)
            _buildEmptyAttachment()
          else
            _buildAttachmentPager(),
        ],
      ),
    );
  }

  Widget _buildNoteCard() {
    return _buildCard(
      title: 'Ghi chú thêm',
      icon: Icons.note_alt_rounded,
      child: _buildTextField(
        controller: _noteController,
        label: 'Ghi chú',
        hint: 'Ví dụ: vừa uống thuốc, vừa ăn sáng, đang mệt...',
        maxLines: 3,
        required: false,
      ),
    );
  }

  Widget _buildAttachmentPager() {
    return Column(
      children: [
        SizedBox(
          height: 210,
          child: PageView.builder(
            controller: _previewController,
            itemCount: _attachments.length,
            itemBuilder: (context, index) => _buildAttachmentPreview(
              attachment: _attachments[index],
              index: index,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Vuốt ngang để xem ${_attachments.length} file',
          style: TextStyle(
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildAttachmentPreview({
    required _VitalsAttachment attachment,
    required int index,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F6FA),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: attachment.isImage
                ? GestureDetector(
                    onTap: () => _openGallery(index),
                    child: _buildImagePreview(attachment),
                  )
                : _buildPdfPreview(attachment),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.filled(
              onPressed: () => setState(() => _attachments.removeAt(index)),
              icon: const Icon(Icons.close_rounded, size: 18),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.55),
                foregroundColor: Colors.white,
              ),
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                attachment.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(_VitalsAttachment attachment) {
    if (attachment.path != null) {
      return Image.file(File(attachment.path!), fit: BoxFit.cover);
    }
    if (attachment.bytes != null) {
      return Image.memory(attachment.bytes!, fit: BoxFit.cover);
    }
    return const Center(child: Icon(Icons.image_rounded, size: 48));
  }

  Widget _buildPdfPreview(_VitalsAttachment attachment) {
    return InkWell(
      onTap: () => _openPdfInWebView(attachment),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.picture_as_pdf_rounded, size: 70, color: Colors.red),
          const SizedBox(height: 12),
          const Text(
            'PDF kết quả',
            style: TextStyle(
              color: kPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Chạm để mở bằng WebView',
            style: TextStyle(color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAttachment() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F6FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: kPrimary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Có thể upload nhiều ảnh hoặc PDF phiếu khám. File sẽ được preview trước khi lưu.',
              style: TextStyle(fontWeight: FontWeight.w600, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Widget child,
    Color accentColor = kPrimary,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 26),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: kPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildNumberField({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required num min,
    required num max,
    bool allowDecimal = false,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          allowDecimal ? RegExp(r'^\d*\.?\d{0,1}') : RegExp(r'\d+'),
        ),
      ],
      onChanged: onChanged,
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      validator:
          validator ??
          (value) => _numberValidator(
            value,
            label: label,
            min: min,
            max: max,
            allowDecimal: allowDecimal,
          ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
    int maxLines = 1,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      validator:
          validator ??
          (value) {
            if (required && (value == null || value.trim().isEmpty)) {
              return 'Vui lòng nhập $label';
            }
            return null;
          },
    );
  }

  Widget _buildSelectTile({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _fieldBoxDecoration(),
        child: Row(
          children: [
            Icon(icon, color: kPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: Colors.grey.shade700)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: kPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: kPrimary),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: _fieldBoxDecoration(),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text(subtitle),
        value: value,
        activeThumbColor: kGreen,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildSheetTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: kPrimary.withValues(alpha: 0.08),
        child: Icon(icon, color: kPrimary),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }

  Widget _buildWarning(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.red.shade700),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Colors.red.shade800,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _fieldBoxDecoration() {
    return BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey.shade200),
    );
  }

  void _openGallery(int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _AttachmentGalleryScreen(
          attachments: _attachments,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  void _openPdfInWebView(_VitalsAttachment attachment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _WebFilePreviewScreen(attachment: attachment),
      ),
    );
  }

  String? _numberValidator(
    String? value, {
    required String label,
    required num min,
    required num max,
    bool allowDecimal = false,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Vui lòng nhập $label';

    final number = allowDecimal ? double.tryParse(text) : int.tryParse(text);
    if (number == null) return '$label không hợp lệ';
    if (number < min || number > max) {
      return '$label phải từ $min đến $max';
    }
    return null;
  }

  String? _diastolicValidator(String? value) {
    final base = _numberValidator(
      value,
      label: 'Tâm trương',
      min: 40,
      max: 160,
    );
    if (base != null) return base;

    final systolic = int.tryParse(_systolicController.text);
    final diastolic = int.tryParse(value ?? '');
    if (systolic != null && diastolic != null && diastolic >= systolic) {
      return 'Tâm trương phải nhỏ hơn tâm thu';
    }
    return null;
  }

  bool get _isHighBloodPressure {
    final systolic = int.tryParse(_systolicController.text);
    final diastolic = int.tryParse(_diastolicController.text);
    if (systolic == null || diastolic == null) return false;
    return systolic >= 140 || diastolic >= 90;
  }

  int _toInt(String value) => int.parse(value.trim());

  double _toDouble(String value) => double.parse(value.trim());

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  void _showSnack(String title, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title: $message'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _VitalsAttachment {
  _VitalsAttachment({
    required this.name,
    required this.contentType,
    this.path,
    this.bytes,
  });

  final String name;
  final String contentType;
  final String? path;
  final Uint8List? bytes;
  String? uploadedUrl;

  bool get isImage => contentType.startsWith('image/');

  bool get isPdf => contentType == 'application/pdf';

  factory _VitalsAttachment.fromXFile(XFile file) {
    final name = file.name.isNotEmpty ? file.name : file.path.split('/').last;
    return _VitalsAttachment(
      name: name,
      path: file.path,
      contentType: _contentTypeFromName(name),
    );
  }

  factory _VitalsAttachment.fromPlatformFile(PlatformFile file) {
    return _VitalsAttachment(
      name: file.name,
      path: file.path,
      bytes: file.path == null ? file.bytes : null,
      contentType: _contentTypeFromName(file.name),
    );
  }

  Map<String, dynamic> toFirestore(String url) {
    return {
      'name': name,
      'url': url,
      'contentType': contentType,
      'type': isImage ? 'image' : 'pdf',
    };
  }

  static String _contentTypeFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    return 'image/jpeg';
  }
}

class _AttachmentGalleryScreen extends StatefulWidget {
  const _AttachmentGalleryScreen({
    required this.attachments,
    required this.initialIndex,
  });

  final List<_VitalsAttachment> attachments;
  final int initialIndex;

  @override
  State<_AttachmentGalleryScreen> createState() =>
      _AttachmentGalleryScreenState();
}

class _AttachmentGalleryScreenState extends State<_AttachmentGalleryScreen> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1}/${widget.attachments.length}'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.attachments.length,
        onPageChanged: (value) => setState(() => _index = value),
        itemBuilder: (context, index) {
          final attachment = widget.attachments[index];
          if (!attachment.isImage) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: Colors.red,
                      size: 96,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      attachment.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
            );
          }
          if (attachment.path != null) {
            return InteractiveViewer(
              child: Center(child: Image.file(File(attachment.path!))),
            );
          }
          return InteractiveViewer(
            child: Center(child: Image.memory(attachment.bytes!)),
          );
        },
      ),
    );
  }
}

class _WebFilePreviewScreen extends StatefulWidget {
  const _WebFilePreviewScreen({required this.attachment});

  final _VitalsAttachment attachment;

  @override
  State<_WebFilePreviewScreen> createState() => _WebFilePreviewScreenState();
}

class _WebFilePreviewScreenState extends State<_WebFilePreviewScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted);

    final url = widget.attachment.uploadedUrl;
    if (url != null && url.isNotEmpty) {
      final viewer = widget.attachment.isPdf
          ? 'https://docs.google.com/gview?embedded=1&url=${Uri.encodeComponent(url)}'
          : url;
      _controller.loadRequest(Uri.parse(viewer));
    } else if (widget.attachment.path != null) {
      _controller.loadFile(widget.attachment.path!);
    } else {
      _controller.loadHtmlString(
        '<html><body><h3>Không thể preview file này trước khi upload.</h3></body></html>',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.attachment.name)),
      body: WebViewWidget(controller: _controller),
    );
  }
}

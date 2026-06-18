import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:ungdung_antam/presentation/elder/media/photo_slideshow_view.dart';

class FamilyPhotosScreen extends StatefulWidget {
  const FamilyPhotosScreen({super.key});

  @override
  State<FamilyPhotosScreen> createState() => _FamilyPhotosScreenState();
}

class _FamilyPhotosScreenState extends State<FamilyPhotosScreen> {
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isUploading = false;
  bool _repeatYearly = true;
  DateTime _memoryDate = DateTime.now();
  DateTime? _reminderDate;
  String? _elderDeviceId;
  XFile? _selectedImage;

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSurface = Color(0xFFF7F9FB);

  @override
  void initState() {
    super.initState();
    _loadLinkedData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadLinkedData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data();
    if (data == null || !mounted) return;

    setState(() {
      if (data['role'] == 'elder') {
        _elderDeviceId = _normalizeDeviceId(user.uid);
      } else {
        final linked = data['linked_elders'] as List?;
        if (linked != null && linked.isNotEmpty) {
          _elderDeviceId = _normalizeDeviceId(linked.first.toString());
        }
      }
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _photosStream() {
    final deviceId = _elderDeviceId;
    if (deviceId == null) return null;

    return FirebaseFirestore.instance
        .collection('family_photos')
        .where('device_id', isEqualTo: deviceId)
        .orderBy('date', descending: true)
        .snapshots();
  }

  Future<void> _openUploadSheet() async {
    if (_elderDeviceId == null) {
      _showMessage('Vui lòng kết nối thiết bị trước khi tải ảnh!');
      return;
    }

    _resetForm();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Thêm kỷ niệm gia đình',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: kPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_selectedImage == null)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await _pickImage(
                                  ImageSource.gallery,
                                  setSheetState,
                                );
                              },
                              icon: const Icon(Icons.photo_library_rounded),
                              label: const Text('Chọn ảnh'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await _pickImage(
                                  ImageSource.camera,
                                  setSheetState,
                                );
                              },
                              icon: const Icon(Icons.camera_alt_rounded),
                              label: const Text('Chụp ảnh'),
                            ),
                          ),
                        ],
                      )
                    else
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.file(
                          File(_selectedImage!.path),
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Tiêu đề kỷ niệm',
                        hintText: 'Ví dụ: Chuyến đi Đà Lạt 2022',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _noteController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Lời nhắn cho cha mẹ',
                        hintText: 'Ví dụ: Cả nhà luôn nhớ khoảnh khắc này',
                        prefixIcon: Icon(Icons.favorite_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDateTile(
                      title: 'Ngày kỷ niệm',
                      value: DateFormat('dd/MM/yyyy').format(_memoryDate),
                      icon: Icons.event_rounded,
                      onTap: () async {
                        final picked = await _pickDate(_memoryDate);
                        if (picked != null) {
                          setSheetState(() => _memoryDate = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    _buildDateTile(
                      title: 'Ngày nhắc lại',
                      value: _reminderDate == null
                          ? 'Chưa đặt'
                          : DateFormat('dd/MM/yyyy').format(_reminderDate!),
                      icon: Icons.notifications_active_rounded,
                      onTap: () async {
                        final picked = await _pickDate(
                          _reminderDate ?? DateTime.now(),
                        );
                        if (picked != null) {
                          setSheetState(() => _reminderDate = picked);
                        }
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: kPrimary,
                      value: _repeatYearly,
                      title: const Text('Nhắc lại hằng năm'),
                      subtitle: const Text(
                        'Phù hợp sinh nhật, ngày cưới, ngày họp gia đình.',
                      ),
                      onChanged: (value) {
                        setSheetState(() => _repeatYearly = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _isUploading ? null : _uploadPhoto,
                        icon: _isUploading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.cloud_upload_rounded),
                        label: Text(
                          _isUploading ? 'Đang tải...' : 'Lưu kỷ niệm',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDateTile({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: kPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(value, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(
    ImageSource source,
    void Function(void Function()) setSheetState,
  ) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: source, imageQuality: 75);
    if (image == null) return;
    setSheetState(() => _selectedImage = image);
  }

  Future<DateTime?> _pickDate(DateTime initialDate) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
  }

  Future<void> _uploadPhoto() async {
    if (_elderDeviceId == null) return;
    if (_selectedImage == null) {
      _showMessage('Vui lòng chọn hoặc chụp ảnh trước.');
      return;
    }

    final title = _titleController.text.trim();
    if (title.length < 2) {
      _showMessage('Vui lòng nhập tiêu đề kỷ niệm.');
      return;
    }

    setState(() => _isUploading = true);
    try {
      final fileName = 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child(
        'family_photos/$_elderDeviceId/$fileName',
      );
      await ref.putFile(File(_selectedImage!.path));
      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('family_photos').add({
        'device_id': _elderDeviceId,
        'url': url,
        'title': title,
        'note': _noteController.text.trim(),
        'memory_date': Timestamp.fromDate(_memoryDate),
        'reminder_at': _reminderDate == null
            ? null
            : Timestamp.fromDate(_reminderDate!),
        'repeat_yearly': _repeatYearly,
        'date': FieldValue.serverTimestamp(),
        'created_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context);
      _showMessage('Đã thêm ảnh/kỷ niệm vào album gia đình.');
    } catch (e) {
      _showMessage('Lỗi tải ảnh: $e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _deletePhoto(String docId) async {
    await FirebaseFirestore.instance
        .collection('family_photos')
        .doc(docId)
        .delete();
  }

  void _resetForm() {
    _selectedImage = null;
    _titleController.clear();
    _noteController.clear();
    _memoryDate = DateTime.now();
    _reminderDate = null;
    _repeatYearly = true;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  bool _isMemoryDue(Map<String, dynamic> data) {
    final reminder = _readDate(data['reminder_at']);
    final repeat = data['repeat_yearly'] as bool? ?? false;
    final now = DateTime.now();
    if (reminder == null) return false;
    if (repeat) {
      return reminder.month == now.month && reminder.day == now.day;
    }
    return !reminder.isAfter(DateTime(now.year, now.month, now.day, 23, 59));
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        title: const Text(
          'Album ảnh gia đình',
          style: TextStyle(fontWeight: FontWeight.bold, color: kPrimary),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: kPrimary),
        actions: [
          IconButton(
            tooltip: 'Trình chiếu ảnh',
            icon: const Icon(Icons.slideshow_rounded, color: kPrimary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PhotoSlideshowScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _elderDeviceId == null
          ? const Center(child: Text('Chưa kết nối thiết bị để xem ảnh.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _photosStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Album đang trống. Hãy tải lên những kỷ niệm đầu tiên!',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.74,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    return _buildPhotoCard(docs[index]);
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        onPressed: _openUploadSheet,
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('Thêm ảnh'),
      ),
    );
  }

  Widget _buildPhotoCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final url = (data['url'] ?? '').toString();
    final title = (data['title'] ?? 'Kỷ niệm gia đình').toString();
    final note = (data['note'] ?? '').toString();
    final reminder = _readDate(data['reminder_at']);
    final isDue = _isMemoryDue(data);

    return GestureDetector(
      onTap: () => _showPreview(data),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                    child: Image.network(
                      url,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                  if (isDue)
                    Positioned(top: 8, left: 8, child: _badge('Hôm nay')),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      onSelected: (value) {
                        if (value == 'delete') _deletePhoto(doc.id);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'delete', child: Text('Xóa ảnh')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (note.isNotEmpty)
                    Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  if (reminder != null)
                    Text(
                      'Nhắc: ${DateFormat('dd/MM/yyyy').format(reminder)}',
                      style: const TextStyle(fontSize: 11, color: kPrimary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF00A63E),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showPreview(Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network(data['url'], fit: BoxFit.contain),
            ),
            const SizedBox(height: 12),
            Text(
              (data['title'] ?? 'Kỷ niệm gia đình').toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            if ((data['note'] ?? '').toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  data['note'].toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            const SizedBox(height: 12),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

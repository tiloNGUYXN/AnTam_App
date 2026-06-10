import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FamilyPhotosScreen extends StatefulWidget {
  const FamilyPhotosScreen({super.key});

  @override
  State<FamilyPhotosScreen> createState() => _FamilyPhotosScreenState();
}

class _FamilyPhotosScreenState extends State<FamilyPhotosScreen> {
  bool _isUploading = false;
  String? _elderDeviceId;

  @override
  void initState() {
    super.initState();
    _loadLinkedData();
  }

  Future<void> _loadLinkedData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data();
    if (data == null) return;
    if (!mounted) return;

    setState(() {
      if (data['role'] == 'elder') {
        _elderDeviceId = 'AT-${user.uid.substring(0, 6).toUpperCase()}';
      } else {
        final linked = data['linked_elders'] as List?;
        if (linked != null && linked.isNotEmpty) {
          _elderDeviceId = linked[0];
        }
      }
    });
  }

  // HÀM CHỌN VÀ TẢI ẢNH LÊN
  Future<void> _pickAndUploadPhoto() async {
    if (_elderDeviceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Vui lòng kết nối thiết bị trước khi tải ảnh!"),
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (image == null) return;
    if (!mounted) return;

    setState(() => _isUploading = true);

    try {
      // 1. Tải lên Storage theo thư mục của thiết bị người già
      String fileName = 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference ref = FirebaseStorage.instance.ref().child(
        'family_photos/$_elderDeviceId/$fileName',
      );
      await ref.putFile(File(image.path));

      // 2. Lấy URL và lưu vào Firestore kèm theo device_id
      String url = await ref.getDownloadURL();
      await FirebaseFirestore.instance.collection('family_photos').add({
        'device_id': _elderDeviceId,
        'url': url,
        'title': 'Kỷ niệm gia đình',
        'date': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Đã thêm ảnh vào kho lưu trữ chung!"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text("Lỗi: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        title: const Text(
          "Kho ảnh Gia đình",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF00385E),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF00385E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _elderDeviceId == null
          ? const Center(child: Text("Chưa kết nối thiết bị để xem ảnh."))
          : Stack(
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('family_photos')
                      .where('device_id', isEqualTo: _elderDeviceId)
                      .orderBy('date', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "Kho ảnh đang trống. Hãy tải lên những kỷ niệm đầu tiên!",
                        ),
                      );
                    }

                    final docs = snapshot.data!.docs;

                    return GridView.builder(
                      padding: const EdgeInsets.all(24),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.8,
                          ),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        var data = docs[index].data() as Map<String, dynamic>;
                        return _buildPhotoCard(data);
                      },
                    );
                  },
                ),
                if (_isUploading)
                  Container(
                    color: Colors.black26,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: Colors.white),
                          SizedBox(height: 16),
                          Text(
                            "Đang tải ảnh lên...",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00385E),
        onPressed: _pickAndUploadPhoto,
        child: const Icon(Icons.add_a_photo, color: Colors.white),
      ),
    );
  }

  Widget _buildPhotoCard(Map<String, dynamic> data) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => Dialog(
            backgroundColor: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(data['url'], fit: BoxFit.contain),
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
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                child: Image.network(
                  data['url'],
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                data['title'] ?? "Kỷ niệm",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

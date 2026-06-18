import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _relationController = TextEditingController();
  bool _isPrimary = false;
  String? _elderDeviceId;
  String? _editingContactId;

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kDanger = Color(0xFFBA1A1A);

  @override
  void initState() {
    super.initState();
    _loadLinkedElder();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationController.dispose();
    super.dispose();
  }

  Future<void> _loadLinkedElder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final linkedElders = doc.data()?['linked_elders'] as List?;
    if (linkedElders != null && linkedElders.isNotEmpty && mounted) {
      setState(() {
        _elderDeviceId = _normalizeDeviceId(linkedElders.first.toString());
      });
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _contactsStream() {
    final deviceId = _elderDeviceId;
    if (deviceId == null) return null;

    return FirebaseFirestore.instance
        .collection('emergency_contacts')
        .where('device_id', isEqualTo: deviceId)
        .snapshots();
  }

  Future<void> _saveContact() async {
    if (_elderDeviceId == null || !_formKey.currentState!.validate()) return;

    final contacts = FirebaseFirestore.instance.collection(
      'emergency_contacts',
    );
    final data = <String, dynamic>{
      'device_id': _elderDeviceId,
      'name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'relation': _relationController.text.trim(),
      'is_primary': _isPrimary,
      'updated_at': FieldValue.serverTimestamp(),
    };

    if (_isPrimary) {
      final existing = await contacts
          .where('device_id', isEqualTo: _elderDeviceId)
          .where('is_primary', isEqualTo: true)
          .get();
      for (final doc in existing.docs) {
        if (doc.id != _editingContactId) {
          await doc.reference.update({'is_primary': false});
        }
      }
    }

    if (_editingContactId == null) {
      await contacts.add({...data, 'created_at': FieldValue.serverTimestamp()});
    } else {
      await contacts.doc(_editingContactId).set(data, SetOptions(merge: true));
    }

    if (!mounted) return;
    Navigator.pop(context);
    _clearForm();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã lưu danh bạ khẩn cấp')));
  }

  Future<void> _callPhone(
    String phone, {
    String contactName = 'Liên hệ khẩn cấp',
  }) async {
    if (_elderDeviceId != null) {
      await FirebaseFirestore.instance.collection('call_logs').add({
        'device_id': _elderDeviceId,
        'phone': phone,
        'contact_name': contactName,
        'direction': 'outgoing',
        'status': 'attempted',
        'source': 'emergency_contacts',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _callPhoneFromContact(String name, String phone) {
    return _callPhone(phone, contactName: name);
  }

  Future<void> _deleteContact(String contactId) async {
    await FirebaseFirestore.instance
        .collection('emergency_contacts')
        .doc(contactId)
        .delete();
  }

  void _showContactSheet({QueryDocumentSnapshot<Map<String, dynamic>>? doc}) {
    _clearForm();
    if (doc != null) {
      final data = doc.data();
      _editingContactId = doc.id;
      _nameController.text = (data['name'] ?? '').toString();
      _phoneController.text = (data['phone'] ?? '').toString();
      _relationController.text = (data['relation'] ?? '').toString();
      _isPrimary = data['is_primary'] as bool? ?? false;
    }

    showModalBottomSheet(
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
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc == null ? 'Thêm liên hệ SOS' : 'Cập nhật liên hệ',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: kPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Tên người liên hệ',
                        prefixIcon: Icon(Icons.person_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 2) {
                          return 'Vui lòng nhập tên hợp lệ';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Số điện thoại',
                        prefixIcon: Icon(Icons.phone_rounded),
                      ),
                      validator: (value) {
                        final phone = value?.replaceAll(RegExp(r'\s+'), '');
                        if (phone == null || phone.length < 9) {
                          return 'Vui lòng nhập số điện thoại hợp lệ';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _relationController,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Quan hệ',
                        hintText: 'Con trai, con gái, bác sĩ...',
                        prefixIcon: Icon(Icons.family_restroom_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isPrimary,
                      activeThumbColor: kPrimary,
                      title: const Text('Liên hệ ưu tiên'),
                      subtitle: const Text(
                        'Số này sẽ được dùng nhanh trong màn SOS.',
                      ),
                      onChanged: (value) {
                        setSheetState(() => _isPrimary = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _saveContact,
                        icon: const Icon(Icons.save_rounded),
                        label: const Text(
                          'Lưu liên hệ',
                          style: TextStyle(fontWeight: FontWeight.bold),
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

  void _clearForm() {
    _editingContactId = null;
    _nameController.clear();
    _phoneController.clear();
    _relationController.clear();
    _isPrimary = false;
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        title: const Text(
          'Danh bạ khẩn cấp',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: _elderDeviceId == null
          ? const Center(child: Text('Vui lòng kết nối thiết bị trước.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _contactsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final contacts = [...snapshot.data?.docs ?? []];
                contacts.sort((a, b) {
                  final aPrimary = a.data()['is_primary'] as bool? ?? false;
                  final bPrimary = b.data()['is_primary'] as bool? ?? false;
                  if (aPrimary != bPrimary) return aPrimary ? -1 : 1;
                  final aName = (a.data()['name'] ?? '').toString();
                  final bName = (b.data()['name'] ?? '').toString();
                  return aName.compareTo(bName);
                });
                if (contacts.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Chưa có liên hệ khẩn cấp. Hãy thêm người thân hoặc bác sĩ để gọi nhanh khi có SOS.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: contacts.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doc = contacts[index];
                    final data = doc.data();
                    final name = (data['name'] ?? 'Người thân').toString();
                    final phone = (data['phone'] ?? '').toString();
                    final relation = (data['relation'] ?? '').toString();
                    final isPrimary = data['is_primary'] as bool? ?? false;

                    return Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isPrimary
                              ? kDanger.withValues(alpha: 0.3)
                              : Colors.black12,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: isPrimary
                              ? const Color(0xFFFFDBD0)
                              : const Color(0xFFD8E6DC),
                          child: Icon(
                            isPrimary
                                ? Icons.emergency_rounded
                                : Icons.person_rounded,
                            color: isPrimary ? kDanger : kPrimary,
                          ),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          [
                            if (relation.isNotEmpty) relation,
                            phone,
                            if (isPrimary) 'Liên hệ ưu tiên',
                          ].join(' • '),
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'Gọi',
                              icon: const Icon(
                                Icons.call_rounded,
                                color: Colors.green,
                              ),
                              onPressed: phone.isEmpty
                                  ? null
                                  : () => _callPhoneFromContact(name, phone),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showContactSheet(doc: doc);
                                }
                                if (value == 'delete') {
                                  _deleteContact(doc.id);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Sửa'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Xóa'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        onPressed: _elderDeviceId == null ? null : _showContactSheet,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Thêm liên hệ'),
      ),
    );
  }
}

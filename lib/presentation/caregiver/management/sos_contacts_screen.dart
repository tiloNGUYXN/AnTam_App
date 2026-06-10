import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String? _elderDeviceId;

  @override
  void initState() {
    super.initState();
    _loadLinkedElder();
  }

  Future<void> _loadLinkedElder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final linkedElders = doc.data()?['linked_elders'] as List?;
      if (linkedElders != null && linkedElders.isNotEmpty) {
        setState(() {
          _elderDeviceId = linkedElders.first;
        });
      }
    }
  }

  void _addContact() async {
    if (_elderDeviceId == null ||
        _nameController.text.isEmpty ||
        _phoneController.text.isEmpty) {
      return;
    }

    await FirebaseFirestore.instance
        .collection('safe_zones')
        .doc(_elderDeviceId)
        .collection('sos_contacts')
        .add({
          'name': _nameController.text,
          'phone': _phoneController.text,
          'created_at': FieldValue.serverTimestamp(),
        });

    _nameController.clear();
    _phoneController.clear();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Danh bạ khẩn cấp"),
        backgroundColor: const Color(0xFF00385E),
        foregroundColor: Colors.white,
      ),
      body: _elderDeviceId == null
          ? const Center(child: Text("Vui lòng kết nối thiết bị trước."))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('safe_zones')
                  .doc(_elderDeviceId)
                  .collection('sos_contacts')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final contacts = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: contacts.length,
                  itemBuilder: (context, index) {
                    final data = contacts[index].data() as Map<String, dynamic>;
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFFFDBD0),
                          child: Icon(Icons.person, color: Color(0xFF671B00)),
                        ),
                        title: Text(
                          data['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(data['phone']),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () => contacts[index].reference.delete(),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00385E),
        onPressed: () => _showAddDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Thêm liên hệ SOS"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Tên người thân"),
            ),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: "Số điện thoại"),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Hủy"),
          ),
          ElevatedButton(onPressed: _addContact, child: const Text("Lưu")),
        ],
      ),
    );
  }
}

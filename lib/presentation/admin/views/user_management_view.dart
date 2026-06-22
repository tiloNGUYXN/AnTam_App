import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class UserManagementView extends StatefulWidget {
  const UserManagementView({super.key});

  @override
  State<UserManagementView> createState() => _UserManagementViewState();
}

class _UserManagementViewState extends State<UserManagementView> {
  final _searchController = TextEditingController();
  String _keyword = '';

  static const Color kPrimary = Color(0xFF00385E);
  static const roles = ['elder', 'caregiver', 'admin'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quản lý Người dùng',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Quản lý tài khoản, xác thực và phân quyền elder/caregiver/admin theo thời gian thực.',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              SizedBox(
                width: 440,
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() => _keyword = value.trim().toLowerCase());
                  },
                  decoration: InputDecoration(
                    hintText: 'Tìm tên, email, SĐT, vai trò...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              _buildSummaryChips(),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _buildErrorState(snapshot.error);
                  }

<<<<<<< HEAD
                  final users = <QueryDocumentSnapshot<Map<String, dynamic>>>[
                    ...snapshot.data?.docs ?? [],
                  ];
=======
                  final users =
                      (snapshot.data?.docs ??
                              <QueryDocumentSnapshot<Map<String, dynamic>>>[])
                          .toList();
>>>>>>> 4e6dc0b8b7a57444a5d12973bfb7b750f7203f2e
                  users.sort((a, b) {
                    final aData = a.data();
                    final bData = b.data();
                    final aDate = _readDate(
                      aData['created_at'] ?? aData['createdAt'],
                    );
                    final bDate = _readDate(
                      bData['created_at'] ?? bData['createdAt'],
                    );
                    return (bDate ?? DateTime.fromMillisecondsSinceEpoch(0))
                        .compareTo(
                          aDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                        );
                  });

                  final filtered = users.where(_matchesSearch).toList();
                  if (filtered.isEmpty) {
                    return const Center(
                      child: Text('Không có người dùng phù hợp.'),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      return _buildUserRow(filtered[index]);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryChips() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final elder = docs.where((d) => d.data()['role'] == 'elder').length;
        final caregiver = docs.where((d) {
          final role = d.data()['role'];
          return role == 'caregiver' || role == 'carer';
        }).length;
        final admin = docs.where((d) => d.data()['role'] == 'admin').length;
        return Wrap(
          spacing: 10,
          children: [
            _buildSmallChip('Elder: $elder', Colors.green),
            _buildSmallChip('Caregiver: $caregiver', kPrimary),
            _buildSmallChip('Admin: $admin', Colors.deepPurple),
          ],
        );
      },
    );
  }

  Widget _buildUserRow(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final name = (data['name'] ?? data['fullName'] ?? 'Chưa đặt tên')
        .toString();
    final email = (data['email'] ?? '').toString();
    final phone = (data['phone'] ?? '').toString();
    final role = _normalizeRole((data['role'] ?? 'elder').toString());
    final disabled = data['disabled'] as bool? ?? false;
    final deviceId = (data['device_id'] ?? '').toString();
    final createdAt = _readDate(data['created_at'] ?? data['createdAt']);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      leading: CircleAvatar(
        backgroundColor: disabled
            ? Colors.grey.shade200
            : kPrimary.withValues(alpha: 0.08),
        child: Icon(
          disabled ? Icons.person_off_rounded : Icons.person_rounded,
          color: disabled ? Colors.grey : kPrimary,
        ),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(
        [
          if (email.isNotEmpty) email,
          if (phone.isNotEmpty) phone,
          if (deviceId.isNotEmpty) 'Device: $deviceId',
          if (createdAt != null) DateFormat('dd/MM/yyyy').format(createdAt),
        ].join(' • '),
      ),
      trailing: Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DropdownButton<String>(
            value: role,
            underline: const SizedBox.shrink(),
            items: roles.map((item) {
              return DropdownMenuItem(value: item, child: Text(item));
            }).toList(),
            onChanged: (value) {
              if (value != null) _updateRole(doc.id, value, name);
            },
          ),
          _buildRoleChip(role),
          Switch(
            value: !disabled,
            activeThumbColor: kPrimary,
            onChanged: (enabled) => _setUserEnabled(doc.id, enabled, name),
          ),
        ],
      ),
    );
  }

  bool _matchesSearch(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    if (_keyword.isEmpty) return true;
    final data = doc.data();
    final text = [
      doc.id,
      data['name'],
      data['fullName'],
      data['email'],
      data['phone'],
      data['role'],
      data['device_id'],
    ].whereType<Object>().join(' ').toLowerCase();
    return text.contains(_keyword);
  }

  Future<void> _updateRole(String uid, String role, String name) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'role': role,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _writeAdminLog(
      action: 'update_user_role',
      targetId: uid,
      message: 'Đổi vai trò $name thành $role',
    );
  }

  Future<void> _setUserEnabled(String uid, bool enabled, String name) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'disabled': !enabled,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _writeAdminLog(
      action: enabled ? 'enable_user' : 'disable_user',
      targetId: uid,
      message: '${enabled ? 'Mở khóa' : 'Khóa'} tài khoản $name',
    );
  }

  Future<void> _writeAdminLog({
    required String action,
    required String targetId,
    required String message,
  }) async {
    final admin = FirebaseAuth.instance.currentUser;
    await FirebaseFirestore.instance.collection('system_logs').add({
      'actor_uid': admin?.uid,
      'actor_email': admin?.email,
      'action': action,
      'target_id': targetId,
      'message': message,
      'level': 'info',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  String _normalizeRole(String role) {
    if (role == 'carer') return 'caregiver';
    if (roles.contains(role)) return role;
    return 'elder';
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Widget _buildRoleChip(String role) {
    final color = role == 'admin'
        ? Colors.deepPurple
        : role == 'elder'
        ? Colors.green
        : kPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSmallChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Không tải được danh sách người dùng.\n$error',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }
}

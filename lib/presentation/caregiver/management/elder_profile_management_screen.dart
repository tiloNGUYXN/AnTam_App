import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ElderProfileManagementScreen extends StatefulWidget {
  const ElderProfileManagementScreen({super.key});

  @override
  State<ElderProfileManagementScreen> createState() =>
      _ElderProfileManagementScreenState();
}

class _ElderProfileManagementScreenState
    extends State<ElderProfileManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _birthYearController = TextEditingController();
  final _addressController = TextEditingController();
  final _medicalNoteController = TextEditingController();

  List<_LinkedElderProfile> _elders = [];
  _LinkedElderProfile? _selectedElder;
  bool _isLoading = true;
  bool _isSaving = false;

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kBackground = Color(0xFFF7F9FB);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF54615A);

  @override
  void initState() {
    super.initState();
    _loadLinkedElders();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _birthYearController.dispose();
    _addressController.dispose();
    _medicalNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadLinkedElders() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final db = FirebaseFirestore.instance;
      final carerDoc = await db.collection('users').doc(user.uid).get();
      final carerData = carerDoc.data() ?? {};
      final role = (carerData['role'] ?? '').toString().toLowerCase();
      final profiles = <_LinkedElderProfile>[];

      if (role == 'elder') {
        profiles.add(_LinkedElderProfile.fromDoc(carerDoc));
      } else {
        final linkedUidSet = <String>{};
        final linkedDeviceSet = <String>{};

        final linkedUids = carerData['linked_elder_uids'] as List?;
        if (linkedUids != null) {
          linkedUidSet.addAll(
            linkedUids
                .map((item) => item.toString())
                .where((id) => id.isNotEmpty),
          );
        }

        final linkedDevices = carerData['linked_elders'] as List?;
        if (linkedDevices != null) {
          linkedDeviceSet.addAll(
            linkedDevices
                .map((item) => _normalizeDeviceId(item.toString()))
                .where((id) => id.isNotEmpty),
          );
        }

        for (final uid in linkedUidSet) {
          final elderDoc = await db.collection('users').doc(uid).get();
          if (elderDoc.exists) {
            profiles.add(_LinkedElderProfile.fromDoc(elderDoc));
          }
        }

        final knownUids = profiles.map((elder) => elder.uid).toSet();
        for (final deviceId in linkedDeviceSet) {
          final elderQuery = await db
              .collection('users')
              .where('role', isEqualTo: 'elder')
              .where('device_id', isEqualTo: deviceId)
              .limit(1)
              .get();
          if (elderQuery.docs.isEmpty) continue;
          final elder = _LinkedElderProfile.fromDoc(elderQuery.docs.first);
          if (!knownUids.contains(elder.uid)) profiles.add(elder);
        }
      }

      profiles.sort((a, b) => a.name.compareTo(b.name));

      if (!mounted) return;
      setState(() {
        _elders = profiles;
        _selectedElder = profiles.isEmpty ? null : profiles.first;
        _isLoading = false;
      });
      _fillForm(_selectedElder);
    } catch (e) {
      debugPrint('Loi tai ho so nguoi than: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack('Không tải được hồ sơ người thân.', isError: true);
    }
  }

  void _fillForm(_LinkedElderProfile? elder) {
    _nameController.text = elder?.name ?? '';
    _phoneController.text = elder?.phone ?? '';
    _birthYearController.text = elder?.birthYear ?? '';
    _addressController.text = elder?.address ?? '';
    _medicalNoteController.text = elder?.medicalNote ?? '';
  }

  Future<void> _saveProfile() async {
    final elder = _selectedElder;
    if (elder == null || !_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final data = {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'birth_year': _birthYearController.text.trim(),
        'address': _addressController.text.trim(),
        'medical_note': _medicalNoteController.text.trim(),
        'profile_updated_by': FirebaseAuth.instance.currentUser?.uid,
        'updated_at': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(elder.uid)
          .set(data, SetOptions(merge: true));

      if (!mounted) return;
      setState(() {
        _selectedElder = elder.copyWith(data);
        _elders = _elders
            .map((item) => item.uid == elder.uid ? _selectedElder! : item)
            .toList();
      });
      _showSnack('Đã cập nhật hồ sơ người thân.');
    } catch (e) {
      debugPrint('Loi luu ho so nguoi than: $e');
      if (mounted) _showSnack('Không lưu được hồ sơ.', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFBA1A1A) : kPrimaryContainer,
      ),
    );
  }

  static String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('AT-')) return value.toUpperCase();
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kBackground,
        elevation: 0,
        foregroundColor: kPrimary,
        title: const Text(
          'Hồ sơ người thân',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _elders.isEmpty
          ? _buildEmptyState()
          : _buildContent(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: kPrimary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.people_alt_outlined,
                color: kPrimary,
                size: 42,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Chưa liên kết người thân',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: kOnSurface,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Hãy quét mã QR hoặc nhập mã liên kết của cha mẹ để quản lý hồ sơ.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kOnSurfaceVariant, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProfileHeader(),
          const SizedBox(height: 18),
          if (_elders.length > 1) _buildElderSelector(),
          if (_elders.length > 1) const SizedBox(height: 18),
          _buildProfileForm(),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    final elder = _selectedElder!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kPrimary, kPrimaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: Colors.white.withValues(alpha: 0.16),
            child: Text(
              elder.initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  elder.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  elder.deviceId.isEmpty
                      ? 'Chưa có mã thiết bị'
                      : elder.deviceId,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildElderSelector() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedElder?.uid,
      isExpanded: true,
      decoration: _inputDecoration(
        label: 'Chọn người thân',
        icon: Icons.family_restroom_rounded,
      ),
      items: _elders
          .map(
            (elder) => DropdownMenuItem(
              value: elder.uid,
              child: Text(elder.name, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (uid) {
        final elder = _elders.firstWhere((item) => item.uid == uid);
        setState(() => _selectedElder = elder);
        _fillForm(elder);
      },
    );
  }

  Widget _buildProfileForm() {
    return Form(
      key: _formKey,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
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
            const Text(
              'Thông tin hồ sơ',
              style: TextStyle(
                color: kPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _nameController,
              decoration: _inputDecoration(
                label: 'Họ và tên',
                icon: Icons.person_outline_rounded,
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Nhập họ tên' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: _inputDecoration(
                label: 'Số điện thoại',
                icon: Icons.phone_outlined,
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Nhập số điện thoại';
                if (text.length < 9) return 'Số điện thoại chưa hợp lệ';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _birthYearController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: _inputDecoration(
                label: 'Năm sinh',
                icon: Icons.cake_outlined,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _addressController,
              minLines: 1,
              maxLines: 2,
              decoration: _inputDecoration(
                label: 'Địa chỉ',
                icon: Icons.home_outlined,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _medicalNoteController,
              minLines: 2,
              maxLines: 4,
              decoration: _inputDecoration(
                label: 'Ghi chú sức khỏe',
                icon: Icons.medical_information_outlined,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [kPrimary, kPrimaryContainer],
                  ),
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: _isSaving ? null : _saveProfile,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(Icons.save_rounded, color: Colors.white),
                  label: Text(
                    _isSaving ? 'ĐANG LƯU...' : 'LƯU HỒ SƠ',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: kPrimary),
      filled: true,
      fillColor: kBackground,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: kPrimary, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFBA1A1A)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFBA1A1A), width: 1.4),
      ),
    );
  }
}

class _LinkedElderProfile {
  const _LinkedElderProfile({
    required this.uid,
    required this.name,
    required this.phone,
    required this.deviceId,
    required this.birthYear,
    required this.address,
    required this.medicalNote,
  });

  final String uid;
  final String name;
  final String phone;
  final String deviceId;
  final String birthYear;
  final String address;
  final String medicalNote;

  String get initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'A' : trimmed.characters.first.toUpperCase();
  }

  factory _LinkedElderProfile.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return _LinkedElderProfile(
      uid: doc.id,
      name: (data['name'] ?? data['fullName'] ?? 'Người thân').toString(),
      phone: (data['phone'] ?? '').toString(),
      deviceId: (data['device_id'] ?? '').toString(),
      birthYear: (data['birth_year'] ?? data['birthYear'] ?? '').toString(),
      address: (data['address'] ?? '').toString(),
      medicalNote: (data['medical_note'] ?? data['medicalNote'] ?? '')
          .toString(),
    );
  }

  _LinkedElderProfile copyWith(Map<String, dynamic> data) {
    return _LinkedElderProfile(
      uid: uid,
      name: (data['name'] ?? name).toString(),
      phone: (data['phone'] ?? phone).toString(),
      deviceId: deviceId,
      birthYear: (data['birth_year'] ?? birthYear).toString(),
      address: (data['address'] ?? address).toString(),
      medicalNote: (data['medical_note'] ?? medicalNote).toString(),
    );
  }
}

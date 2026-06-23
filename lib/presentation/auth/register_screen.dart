import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Biến lưu vai trò người dùng chọn
  String _selectedRole = 'carer';

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const String kLogoAsset = 'assets/icon/app_icon.png';

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    String name = _nameController.text.trim();
    String phone = _phoneController.text.trim().replaceAll(' ', '');
    String password = _passwordController.text.trim();
    String confirmPass = _confirmPasswordController.text.trim();

    if (name.isEmpty ||
        phone.isEmpty ||
        password.isEmpty ||
        confirmPass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Vui lòng nhập đầy đủ thông tin!"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (password != confirmPass) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Mật khẩu xác nhận không khớp!"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Tự động tạo email ảo từ SĐT để đăng ký Firebase
    String emailToRegister = phone;
    if (!phone.contains('@')) {
      emailToRegister = "$phone@antam.com";
    }

    try {
      UserCredential credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailToRegister,
            password: password,
          );

      final uid = credential.user!.uid;
      final deviceId = _selectedRole == 'elder'
          ? 'AT-${uid.substring(0, 6).toUpperCase()}'
          : null;

      // Lưu thông tin kèm theo VAI TRÒ (Role) đã chọn
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': name,
        'phone': phone,
        'email': emailToRegister,
        'role': _selectedRole, // Lưu giá trị động từ Dropdown
        'device_id': deviceId,
        'linked_elders': [],
        'created_at': FieldValue.serverTimestamp(),
      });

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Đăng ký thành công!"),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String msg = "Lỗi đăng ký!";
      if (e.code == 'email-already-in-use') {
        msg = "Số điện thoại này đã được sử dụng.";
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 450),
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildHeroHeader(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Tạo Tài Khoản",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: kOnSurface,
                        ),
                      ),
                      const SizedBox(height: 32),

                      _buildLabel("Họ và Tên"),
                      _buildTextField(
                        icon: Icons.person_outline,
                        hint: "Nhập họ và tên",
                        controller: _nameController,
                      ),
                      const SizedBox(height: 20),

                      _buildLabel("Số Điện Thoại"),
                      _buildTextField(
                        icon: Icons.phone_outlined,
                        hint: "Nhập số điện thoại",
                        controller: _phoneController,
                        isPhone: true,
                      ),
                      const SizedBox(height: 20),

                      _buildLabel("Vai trò"),
                      _buildRoleField(),
                      const SizedBox(height: 20),

                      _buildLabel("Mật khẩu"),
                      _buildPasswordField(
                        hint: "Nhập mật khẩu",
                        isObscure: _obscurePassword,
                        controller: _passwordController,
                        onToggle: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      const SizedBox(height: 20),

                      _buildLabel("Xác nhận mật khẩu"),
                      _buildPasswordField(
                        hint: "Nhập lại mật khẩu",
                        isObscure: _obscureConfirmPassword,
                        controller: _confirmPasswordController,
                        onToggle: () => setState(
                          () => _obscureConfirmPassword =
                              !_obscureConfirmPassword,
                        ),
                      ),
                      const SizedBox(height: 40),

                      _buildRegisterButton(),
                      const SizedBox(height: 24),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            "Đã có tài khoản? Đăng nhập",
                            style: TextStyle(
                              color: kPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Widgets bổ trợ ---
  Widget _buildHeroHeader() {
    return Container(
      height: 180,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _buildHeroImageFallback(),
          Image.network(
            'https://images.unsplash.com/photo-1581056771107-24ca5f033842?q=80&w=1000&auto=format&fit=crop',
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const SizedBox.shrink();
            },
            errorBuilder: (context, error, stackTrace) {
              return const SizedBox.shrink();
            },
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, kPrimary.withValues(alpha: 0.12)],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroImageFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE1F4FF), Color(0xFFF7F9FB)],
        ),
      ),
      child: Center(
        child: Container(
          width: 92,
          height: 92,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: kPrimary.withValues(alpha: 0.12),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Image.asset(kLogoAsset, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, color: kPrimary),
      ),
    );
  }

  Widget _buildTextField({
    required IconData icon,
    required String hint,
    required TextEditingController controller,
    bool isPhone = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: controller,
        keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(icon, color: Colors.grey),
          hintText: hint,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
        ),
      ),
    );
  }

  Widget _buildRoleField() {
    const roles = {
      'carer': 'Người con / Người chăm sóc',
      'elder': 'Cha mẹ / Người cao tuổi',
    };

    return DropdownButtonFormField<String>(
      initialValue: _selectedRole,
      isExpanded: true,
      itemHeight: 56,
      menuMaxHeight: 128,
      alignment: AlignmentDirectional.centerStart,
      icon: const Padding(
        padding: EdgeInsets.only(right: 12),
        child: Icon(Icons.keyboard_arrow_down_rounded),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        prefixIcon: const Icon(
          Icons.family_restroom_rounded,
          color: Colors.grey,
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 52,
          minHeight: 56,
        ),
        contentPadding: const EdgeInsets.fromLTRB(0, 17, 0, 17),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: kPrimary, width: 1.4),
        ),
      ),
      dropdownColor: Colors.white,
      borderRadius: BorderRadius.circular(16),
      style: const TextStyle(
        color: kOnSurface,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      selectedItemBuilder: (context) {
        return roles.values.map((label) {
          return Align(
            alignment: Alignment.centerLeft,
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          );
        }).toList();
      },
      items: roles.entries.map((entry) {
        return DropdownMenuItem<String>(
          value: entry.key,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              entry.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value == null) return;
        setState(() => _selectedRole = value);
      },
    );
  }

  Widget _buildPasswordField({
    required String hint,
    required bool isObscure,
    required TextEditingController controller,
    required VoidCallback onToggle,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey),
          suffixIcon: IconButton(
            icon: Icon(isObscure ? Icons.visibility_off : Icons.visibility),
            onPressed: onToggle,
          ),
          hintText: hint,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
        ),
      ),
    );
  }

  Widget _buildRegisterButton() {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(colors: [kPrimary, kPrimaryContainer]),
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: _isLoading ? null : _handleRegister,
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                "ĐĂNG KÝ",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
      ),
    );
  }
}

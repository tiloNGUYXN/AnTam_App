import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isLoading = false;
  bool _otpSent = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  int? _forceResendingToken;
  String? _verificationId;
  PhoneAuthCredential? _autoCredential;

  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF54615A);

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (kIsWeb) {
      _showMessage(
        "Xác thực OTP bằng số điện thoại đang hỗ trợ tốt nhất trên app mobile.",
        Colors.orange,
      );
      return;
    }

    final phoneRaw = _normalizeLocalPhone(_phoneController.text);
    final phoneE164 = _toVietnamE164(phoneRaw);
    if (phoneRaw == null || phoneE164 == null) {
      _showMessage(
        "Vui lòng nhập số điện thoại Việt Nam hợp lệ.",
        Colors.orange,
      );
      return;
    }

    setState(() => _isLoading = true);

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phoneE164,
      timeout: const Duration(seconds: 60),
      forceResendingToken: _forceResendingToken,
      verificationCompleted: (credential) {
        _autoCredential = credential;
        if (mounted && _otpSent) {
          _showMessage(
            "OTP đã được xác thực tự động. Hãy nhập mật khẩu mới.",
            Colors.green,
          );
        }
      },
      verificationFailed: (error) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showMessage(_getPhoneAuthErrorMessage(error), Colors.red);
      },
      codeSent: (verificationId, forceResendingToken) {
        if (!mounted) return;
        final demoOtp = _demoOtpForPhone(phoneRaw);
        setState(() {
          _isLoading = false;
          _otpSent = true;
          _verificationId = verificationId;
          _forceResendingToken = forceResendingToken;
          if (demoOtp != null) {
            _otpController.text = demoOtp;
          }
        });
        _showOtpSentDialog(phoneE164, demoOtp: demoOtp);
      },
      codeAutoRetrievalTimeout: (verificationId) {
        _verificationId = verificationId;
      },
    );
  }

  Future<void> _confirmOtpAndResetPassword() async {
    final phoneRaw = _normalizeLocalPhone(_phoneController.text);
    final phoneE164 = _toVietnamE164(phoneRaw);
    final otp = _otpController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (phoneRaw == null || phoneE164 == null) {
      _showMessage("Số điện thoại không hợp lệ.", Colors.orange);
      return;
    }
    if (_autoCredential == null &&
        (otp.length < 6 || _verificationId == null)) {
      _showMessage("Vui lòng nhập mã OTP gồm 6 số.", Colors.orange);
      return;
    }
    if (password.length < 6) {
      _showMessage("Mật khẩu mới cần ít nhất 6 ký tự.", Colors.orange);
      return;
    }
    if (password != confirmPassword) {
      _showMessage("Mật khẩu xác nhận không khớp.", Colors.orange);
      return;
    }

    setState(() => _isLoading = true);
    var signedInWithOtp = false;
    try {
      final credential =
          _autoCredential ??
          PhoneAuthProvider.credential(
            verificationId: _verificationId!,
            smsCode: otp,
          );

      // Xac thuc OTP de Cloud Function nhan duoc phone_number trong auth token.
      final userCredential = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
      signedInWithOtp = true;
      final currentUser =
          userCredential.user ?? FirebaseAuth.instance.currentUser;
      final idToken = await currentUser?.getIdToken(true);
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Không lấy được mã xác thực OTP. Vui lòng thử lại.');
      }

      final targetEmail = "$phoneRaw@antam.com".toLowerCase();
      if (currentUser?.email?.toLowerCase() == targetEmail) {
        await currentUser!.updatePassword(password);
      } else {
        final callable = FirebaseFunctions.instanceFor(
          region: 'asia-southeast1',
        ).httpsCallable('resetPasswordWithVerifiedPhone');

        await callable.call({
          'phoneRaw': phoneRaw,
          'phoneE164': phoneE164,
          'newPassword': password,
          'idToken': idToken,
        });
      }

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;
      await _showPasswordResetSuccessDialog();
      if (!mounted) return;
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (signedInWithOtp) {
        await FirebaseAuth.instance.signOut();
      }
      _showMessage(_getPhoneAuthErrorMessage(e), Colors.red);
    } on FirebaseFunctionsException catch (e) {
      if (signedInWithOtp) {
        await FirebaseAuth.instance.signOut();
      }
      _showMessage(_getFunctionErrorMessage(e), Colors.red);
    } catch (e) {
      if (signedInWithOtp) {
        await FirebaseAuth.instance.signOut();
      }
      _showMessage("Không thể đổi mật khẩu: ${e.toString()}", Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String? _normalizeLocalPhone(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s.-]'), '');
    if (cleaned.startsWith('+84') && cleaned.length >= 11) {
      return '0${cleaned.substring(3)}';
    }
    if (cleaned.startsWith('84') && cleaned.length >= 10) {
      return '0${cleaned.substring(2)}';
    }
    if (cleaned.startsWith('0') && cleaned.length >= 10) {
      return cleaned;
    }
    return null;
  }

  String? _toVietnamE164(String? localPhone) {
    if (localPhone == null || !localPhone.startsWith('0')) return null;
    final nationalNumber = localPhone.substring(1);
    if (nationalNumber.length < 9) return null;
    return '+84$nationalNumber';
  }

  String? _demoOtpForPhone(String phoneRaw) {
    // Ma OTP demo phai trung voi Phone numbers for testing trong Firebase Console.
    const demoOtps = {
      '0912345678': '123456',
      '0987654321': '654321',
      '0900000000': '000000',
      '0965529180': '123456',
    };
    return demoOtps[phoneRaw];
  }

  String _getPhoneAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-phone-number':
        return "Số điện thoại không hợp lệ.";
      case 'invalid-verification-code':
      case 'invalid-verification-id':
        return "Mã OTP không đúng hoặc đã hết hạn.";
      case 'too-many-requests':
        return "Bạn yêu cầu OTP quá nhiều lần. Vui lòng thử lại sau.";
      case 'network-request-failed':
        return "Không có kết nối mạng. Vui lòng kiểm tra internet.";
      default:
        return "Xác thực OTP thất bại. Vui lòng thử lại.";
    }
  }

  String _getFunctionErrorMessage(FirebaseFunctionsException e) {
    switch (e.code) {
      case 'not-found':
        final message = e.message ?? "";
        if (message.toLowerCase().contains("tai khoan") ||
            message.toLowerCase().contains("tài khoản")) {
          return "Không tìm thấy tài khoản ứng với số điện thoại này.";
        }
        return "Chưa deploy Cloud Function hoặc sai region asia-southeast1.";
      case 'permission-denied':
        return "Số điện thoại OTP không khớp với tài khoản cần đổi mật khẩu.";
      case 'invalid-argument':
        return e.message ?? "Thông tin đổi mật khẩu chưa hợp lệ.";
      case 'unauthenticated':
        return "Vui lòng xác thực OTP trước khi đổi mật khẩu.";
      case 'unavailable':
        return "Không gọi được Cloud Function. Kiểm tra mạng và deploy backend.";
      default:
        return e.message != null && e.message!.isNotEmpty
            ? "${e.code}: ${e.message}"
            : "Backend chưa đổi được mật khẩu. Vui lòng thử lại.";
    }
  }

  Future<void> _showOtpSentDialog(String phoneE164, {String? demoOtp}) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.36),
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mark_email_read_rounded,
                    color: kPrimary,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  "Mã OTP đã được gửi",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: kOnSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "Vui lòng kiểm tra tin nhắn SMS tại số",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kPrimary.withValues(alpha: 0.12)),
                  ),
                  child: Text(
                    phoneE164,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: kPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (demoOtp != null) ...[
                  const Text(
                    "Mã OTP demo",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: kOnSurfaceVariant,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00A63E).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF00A63E).withValues(alpha: 0.18),
                      ),
                    ),
                    child: Text(
                      demoOtp,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF00A63E),
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  demoOtp == null
                      ? "Sau đó nhập mã OTP vào ô bên dưới để đặt lại mật khẩu."
                      : "Mã OTP demo đã được tự điền vào form bên dưới.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: kOnSurfaceVariant,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [kPrimary, kPrimaryContainer],
                      ),
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "ĐÃ HIỂU",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showPasswordResetSuccessDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.36),
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00A63E).withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: Color(0xFF00A63E),
                    size: 42,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  "Đổi mật khẩu thành công",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: kOnSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Bạn có thể đăng nhập lại bằng mật khẩu mới vừa tạo.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: kOnSurfaceVariant,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [kPrimary, kPrimaryContainer],
                      ),
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "VỀ ĐĂNG NHẬP",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMessage(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      appBar: AppBar(
        title: const Text("Khôi phục mật khẩu"),
        foregroundColor: kPrimary,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        color: kPrimary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.sms_outlined,
                        color: kPrimary,
                        size: 42,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    "Quên mật khẩu?",
                    style: TextStyle(
                      color: kOnSurface,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _otpSent
                        ? "Nhập mã OTP đã nhận và đặt mật khẩu mới cho tài khoản."
                        : "Nhập số điện thoại đã đăng ký. Hệ thống sẽ gửi OTP để xác thực trước khi đổi mật khẩu.",
                    style: const TextStyle(
                      color: kOnSurfaceVariant,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 30),
                  _buildLabel("Số điện thoại"),
                  _buildTextField(
                    controller: _phoneController,
                    hint: "Ví dụ: 0912345678",
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    enabled: !_otpSent && !_isLoading,
                  ),
                  if (_otpSent) ...[
                    const SizedBox(height: 18),
                    _buildLabel("Mã OTP"),
                    _buildTextField(
                      controller: _otpController,
                      hint: "Nhập 6 số OTP",
                      icon: Icons.password_rounded,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 18),
                    _buildLabel("Mật khẩu mới"),
                    _buildPasswordField(
                      controller: _passwordController,
                      hint: "Nhập mật khẩu mới",
                      obscureText: _obscurePassword,
                      onToggle: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    const SizedBox(height: 18),
                    _buildLabel("Xác nhận mật khẩu mới"),
                    _buildPasswordField(
                      controller: _confirmPasswordController,
                      hint: "Nhập lại mật khẩu mới",
                      obscureText: _obscureConfirmPassword,
                      onToggle: () => setState(
                        () =>
                            _obscureConfirmPassword = !_obscureConfirmPassword,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  _buildPrimaryButton(
                    text: _otpSent ? "ĐỔI MẬT KHẨU" : "GỬI OTP",
                    onPressed: _isLoading
                        ? null
                        : (_otpSent ? _confirmOtpAndResetPassword : _sendOtp),
                  ),
                  if (_otpSent) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: _isLoading ? null : _sendOtp,
                        child: const Text(
                          "Gửi lại OTP",
                          style: TextStyle(
                            color: kPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Quay lại đăng nhập",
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
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool enabled = true,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      enabled: enabled,
      decoration: _inputDecoration(hint: hint, icon: icon),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscureText,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      decoration: _inputDecoration(hint: hint, icon: Icons.lock_outline)
          .copyWith(
            suffixIcon: IconButton(
              icon: Icon(obscureText ? Icons.visibility_off : Icons.visibility),
              onPressed: onToggle,
            ),
          ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: kPrimary, width: 1.4),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String text,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: DecoratedBox(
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
          onPressed: onPressed,
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                )
              : Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
        ),
      ),
    );
  }
}

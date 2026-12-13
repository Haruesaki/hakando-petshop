import 'package:flutter/material.dart';

import '../../../../data/repositories/registration_repository.dart';
import '../../../../data/services/api_client.dart';

/// Callback opsional untuk integrasi proses pendaftaran akun pada tahap backend.
typedef RegisterSubmitCallback = Future<void> Function({
  required String fullName,
  required String email,
  required String phone,
  required String password,
});

/// Mengelola state UI, validasi form inline, dan pendaftaran akun
/// untuk layar 04 - Daftar.
class RegisterViewModel extends ChangeNotifier {
  RegisterViewModel({
    this.onRegister,
    RegistrationRepository? registrationRepository,
  }) : _registrationRepository =
            registrationRepository ?? RegistrationRepository();

  final RegisterSubmitCallback? onRegister;
  final RegistrationRepository _registrationRepository;

  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  final FocusNode fullNameFocusNode = FocusNode();
  final FocusNode emailFocusNode = FocusNode();
  final FocusNode phoneFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final FocusNode confirmPasswordFocusNode = FocusNode();
  final FocusNode termsFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool get obscurePassword => _obscurePassword;

  bool _obscureConfirmPassword = true;
  bool get obscureConfirmPassword => _obscureConfirmPassword;

  bool _acceptedTerms = false;
  bool get acceptedTerms => _acceptedTerms;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _fullNameError;
  String? get fullNameError => _fullNameError;

  String? _emailError;
  String? get emailError => _emailError;

  String? _phoneError;
  String? get phoneError => _phoneError;

  String? _passwordError;
  String? get passwordError => _passwordError;

  String? _confirmPasswordError;
  String? get confirmPasswordError => _confirmPasswordError;

  String? _termsError;
  String? get termsError => _termsError;

  String? _submitError;
  String? get submitError => _submitError;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void toggleConfirmPasswordVisibility() {
    _obscureConfirmPassword = !_obscureConfirmPassword;
    notifyListeners();
  }

  void toggleAcceptedTerms() {
    _acceptedTerms = !_acceptedTerms;
    if (_acceptedTerms && _termsError != null) {
      _termsError = null;
    }
    _submitError = null;
    notifyListeners();
  }

  void onFullNameChanged(String _) {
    if (_fullNameError != null || _submitError != null) {
      _fullNameError = null;
      _submitError = null;
      notifyListeners();
    }
  }

  void onEmailChanged(String _) {
    if (_emailError != null || _submitError != null) {
      _emailError = null;
      _submitError = null;
      notifyListeners();
    }
  }

  void onPhoneChanged(String _) {
    if (_phoneError != null || _submitError != null) {
      _phoneError = null;
      _submitError = null;
      notifyListeners();
    }
  }

  void onPasswordChanged(String _) {
    if (_passwordError != null ||
        _confirmPasswordError != null ||
        _submitError != null) {
      _passwordError = null;
      _confirmPasswordError = null;
      _submitError = null;
      notifyListeners();
    }
  }

  void onConfirmPasswordChanged(String _) {
    if (_confirmPasswordError != null || _submitError != null) {
      _confirmPasswordError = null;
      _submitError = null;
      notifyListeners();
    }
  }

  /// Memvalidasi seluruh input pendaftaran dan menjalankan pendaftaran melalui
  /// [RegistrationRepository] (atau callback [onRegister] bila disediakan).
  Future<bool> submitRegister() async {
    if (_isSubmitting) return false;

    final fullName = fullNameController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    _fullNameError = _validateFullName(fullName);
    _emailError = _validateEmail(email);
    _phoneError = _validatePhone(phone);
    _passwordError = _validatePassword(password);
    _confirmPasswordError = _validateConfirmPassword(password, confirmPassword);
    _termsError = _acceptedTerms
        ? null
        : 'Anda harus menyetujui Syarat & Ketentuan Hakando.';
    _submitError = null;

    final hasValidationError = _fullNameError != null ||
        _emailError != null ||
        _phoneError != null ||
        _passwordError != null ||
        _confirmPasswordError != null ||
        _termsError != null;

    if (hasValidationError) {
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      if (onRegister != null) {
        await onRegister!(
          fullName: fullName,
          email: email,
          phone: phone,
          password: password,
        );
      } else {
        await _registrationRepository.register(
          name: fullName,
          email: email,
          phone: phone.isEmpty ? null : phone,
          password: password,
          passwordConfirmation: confirmPassword,
        );
      }
      return true;
    } on ApiException catch (e) {
      _submitError = e.message;
      return false;
    } catch (error) {
      _submitError = error.toString();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  String? _validateFullName(String value) {
    if (value.isEmpty) return 'Nama lengkap wajib diisi.';
    if (value.length < 2) return 'Nama lengkap minimal 2 karakter.';
    return null;
  }

  String? _validateEmail(String value) {
    if (value.isEmpty) return 'Email wajib diisi.';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(value)) {
      return 'Masukkan format email yang valid.';
    }
    return null;
  }

  String? _validatePhone(String value) {
    if (value.isEmpty) return 'Nomor HP wajib diisi.';
    final normalized = value.replaceAll(RegExp(r'[\s\-]'), '');
    final phoneRegex = RegExp(r'^(\+62|62|0)[0-9]{8,13}$');
    if (!phoneRegex.hasMatch(normalized)) {
      return 'Gunakan nomor HP Indonesia (awalan 08 atau +62, 9–14 digit).';
    }
    return null;
  }

  /// Memindahkan fokus ke kontrol pertama yang gagal validasi.
  void focusFirstError() {
    if (_fullNameError != null) {
      fullNameFocusNode.requestFocus();
    } else if (_emailError != null) {
      emailFocusNode.requestFocus();
    } else if (_phoneError != null) {
      phoneFocusNode.requestFocus();
    } else if (_passwordError != null) {
      passwordFocusNode.requestFocus();
    } else if (_confirmPasswordError != null) {
      confirmPasswordFocusNode.requestFocus();
    } else if (_termsError != null) {
      termsFocusNode.requestFocus();
    }
  }

  String? _validatePassword(String value) {
    if (value.isEmpty) return 'Kata sandi wajib diisi.';
    if (value.length < 8) return 'Kata sandi minimal 8 karakter.';
    return null;
  }

  String? _validateConfirmPassword(String password, String confirmPassword) {
    if (confirmPassword.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi.';
    }
    if (confirmPassword != password) {
      return 'Konfirmasi kata sandi tidak cocok.';
    }
    return null;
  }

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    fullNameFocusNode.dispose();
    emailFocusNode.dispose();
    phoneFocusNode.dispose();
    passwordFocusNode.dispose();
    confirmPasswordFocusNode.dispose();
    termsFocusNode.dispose();
    super.dispose();
  }
}

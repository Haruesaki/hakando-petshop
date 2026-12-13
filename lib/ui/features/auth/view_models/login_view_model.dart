import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/services/api_client.dart';

/// Mengelola state UI, validasi, dan proses autentikasi untuk layar 02 - Masuk.
class LoginViewModel extends ChangeNotifier {
  LoginViewModel({AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository();

  final AuthRepository _authRepository;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool get obscurePassword => _obscurePassword;

  bool _rememberMe = false;
  bool get rememberMe => _rememberMe;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  bool _isAdminLogin = false;
  bool get isAdminLogin => _isAdminLogin;

  String? _emailError;
  String? get emailError => _emailError;

  String? _passwordError;
  String? get passwordError => _passwordError;

  String? _submitError;
  String? get submitError => _submitError;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void toggleRememberMe() {
    _rememberMe = !_rememberMe;
    notifyListeners();
  }

  void onEmailChanged(String _) {
    if (_emailError != null || _submitError != null) {
      _emailError = null;
      _submitError = null;
      notifyListeners();
    }
  }

  void onPasswordChanged(String _) {
    if (_passwordError != null || _submitError != null) {
      _passwordError = null;
      _submitError = null;
      notifyListeners();
    }
  }

  /// Memvalidasi input dan mengirim request POST /api/login ke Mola Store API.
  Future<bool> submitLogin() async {
    if (_isSubmitting) return false;

    final email = emailController.text.trim();
    final password = passwordController.text;

    String? nextEmailError;
    String? nextPasswordError;

    if (email.isEmpty) {
      nextEmailError = 'Email wajib diisi.';
    } else if (!_isValidEmail(email)) {
      nextEmailError = 'Masukkan format email yang valid.';
    }

    if (password.isEmpty) {
      nextPasswordError = 'Kata sandi wajib diisi.';
    } else if (password.length < 6) {
      nextPasswordError = 'Kata sandi minimal 6 karakter.';
    }

    _emailError = nextEmailError;
    _passwordError = nextPasswordError;
    _submitError = null;
    _isAdminLogin = false;

    if (_emailError != null || _passwordError != null) {
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final authResponse = await _authRepository.login(
        email: email,
        password: password,
        rememberMe: _rememberMe,
      );
      final dto = authResponse.user;
      if (dto != null) {
        _isAdminLogin = dto.toDomain(existingPets: const []).isAdmin;
      } else {
        _isAdminLogin = email.toLowerCase().startsWith('admin@');
      }
      return true;
    } on ApiException catch (e) {
      _submitError = e.message;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  bool _isValidEmail(String value) {
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return emailRegex.hasMatch(value);
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
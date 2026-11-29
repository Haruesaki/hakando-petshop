import 'package:flutter/material.dart';

/// Mengelola state UI dan validasi untuk layar 02 - Masuk.
///
/// Pada fase antarmuka awal, autentikasi masih disimulasikan secara lokal.
/// Nantinya AuthRepository akan diinjeksikan melalui constructor.
class LoginViewModel extends ChangeNotifier {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool get obscurePassword => _obscurePassword;

  bool _rememberMe = true;
  bool get rememberMe => _rememberMe;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _emailError;
  String? get emailError => _emailError;

  String? _passwordError;
  String? get passwordError => _passwordError;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void toggleRememberMe() {
    _rememberMe = !_rememberMe;
    notifyListeners();
  }

  void onEmailChanged(String _) {
    if (_emailError != null) {
      _emailError = null;
      notifyListeners();
    }
  }

  void onPasswordChanged(String _) {
    if (_passwordError != null) {
      _passwordError = null;
      notifyListeners();
    }
  }

  /// Memvalidasi input dan menjalankan proses masuk (placeholder UI-only).
  bool submitLogin() {
    final email = emailController.text.trim();
    final password = passwordController.text;

    String? nextEmailError;
    String? nextPasswordError;

    if (email.isEmpty) {
      nextEmailError = 'Email atau nomor HP wajib diisi.';
    } else if (!_isValidEmailOrPhone(email)) {
      nextEmailError = 'Masukkan format email atau nomor HP yang valid.';
    }

    if (password.isEmpty) {
      nextPasswordError = 'Kata sandi wajib diisi.';
    } else if (password.length < 6) {
      nextPasswordError = 'Kata sandi minimal 6 karakter.';
    }

    _emailError = nextEmailError;
    _passwordError = nextPasswordError;

    if (_emailError != null || _passwordError != null) {
      notifyListeners();
      return false;
    }

    // TODO(auth): Hubungkan ke AuthRepository saat data layer diimplementasikan.
    _isSubmitting = false;
    notifyListeners();
    return true;
  }

  bool _isValidEmailOrPhone(String value) {
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    final phoneRegex = RegExp(r'^[0-9+][0-9\s-]{8,14}$');
    return emailRegex.hasMatch(value) || phoneRegex.hasMatch(value);
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}

import 'package:flutter/foundation.dart';

import '../../../../app/app_routes.dart';
import '../../../../data/services/token_storage_service.dart';

/// Mengelola durasi minimum tampil dan resolusi rute tujuan saat startup.
class SplashViewModel extends ChangeNotifier {
  SplashViewModel({
    TokenStorageService? tokenStorage,
    this.minimumDuration = const Duration(milliseconds: 3800),
  }) : _tokenStorage = tokenStorage ?? TokenStorageService();

  final TokenStorageService _tokenStorage;
  final Duration minimumDuration;

  bool _isResolving = false;
  bool get isResolving => _isResolving;

  /// Menunggu animasi pembuka selesai sekaligus memeriksa ketersediaan token sesi.
  Future<String> resolveNextRoute() async {
    _isResolving = true;
    notifyListeners();

    try {
      final results = await Future.wait<Object?>([
        Future<void>.delayed(minimumDuration),
        _safeReadToken(),
      ]);

      final token = results[1] as String?;
      if (token != null && token.trim().isNotEmpty) {
        return AppRoutes.profile;
      }
      return AppRoutes.login;
    } finally {
      _isResolving = false;
      notifyListeners();
    }
  }

  Future<String?> _safeReadToken() async {
    try {
      return await _tokenStorage.getToken();
    } catch (_) {
      return null;
    }
  }
}

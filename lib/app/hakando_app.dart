import 'dart:async';

import 'package:flutter/material.dart';

import '../data/repositories/catalog_repository.dart';
import '../data/services/auth_session_bus.dart';
import '../ui/core/theme/app_theme.dart';
import 'app_routes.dart';

/// Root widget aplikasi mobile e-commerce petshop Hakando.
class HakandoApp extends StatefulWidget {
  const HakandoApp({
    super.key,
    this.sessionBus,
    this.navigatorKey,
  });

  /// Event bus sesi global opsional untuk injeksi pada pengujian.
  final AuthSessionBus? sessionBus;

  /// Navigator key opsional untuk injeksi pada pengujian.
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  State<HakandoApp> createState() => _HakandoAppState();
}

class _HakandoAppState extends State<HakandoApp> {
  StreamSubscription<AuthSessionExpiredEvent>? _sessionExpiredSubscription;
  bool _isRedirectingUnauthorized = false;

  AuthSessionBus get _sessionBus => widget.sessionBus ?? AuthSessionBus.shared;

  GlobalKey<NavigatorState> get _navigatorKey =>
      widget.navigatorKey ?? AppRoutes.navigatorKey;

  @override
  void initState() {
    super.initState();
    _subscribeSessionBus();
  }

  @override
  void didUpdateWidget(covariant HakandoApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionBus != widget.sessionBus) {
      _subscribeSessionBus();
    }
  }

  void _subscribeSessionBus() {
    _sessionExpiredSubscription?.cancel();
    _sessionExpiredSubscription = _sessionBus.stream.listen(
      _handleSessionExpired,
    );
  }

  void _handleSessionExpired(AuthSessionExpiredEvent event) {
    if (!mounted || _isRedirectingUnauthorized) return;
    _isRedirectingUnauthorized = true;

    _clearLocalCartSafely();

    // Tunda navigasi ke post-frame callback agar lonjakan 401 bersamaan
    // dalam satu siklus event hanya memicu satu kali redirect ke Masuk.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (!mounted) return;
        _navigatorKey.currentState?.pushNamedAndRemoveUntil(
          AppRoutes.login,
          (route) => false,
          arguments: LoginRouteArguments(noticeMessage: event.message),
        );
      } finally {
        scheduleMicrotask(() {
          if (mounted) {
            _isRedirectingUnauthorized = false;
          }
        });
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _clearLocalCartSafely() {
    try {
      CatalogRepository.shared.clearCart();
    } catch (_) {
      // Abaikan kegagalan reset keranjang lokal agar redirect ke Masuk tetap berjalan.
    }
  }

  @override
  void dispose() {
    _sessionExpiredSubscription?.cancel();
    _sessionExpiredSubscription = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hakando',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      onGenerateInitialRoutes: AppRoutes.onGenerateInitialRoutes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}

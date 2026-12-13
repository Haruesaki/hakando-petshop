import 'package:flutter/material.dart';

import '../domain/models/startup_session_result.dart';
import '../domain/models/user_profile.dart';
import '../ui/features/auth/views/login_view.dart';
import '../ui/features/profile/views/profile_view.dart';
import '../ui/features/splash/views/splash_view.dart';

/// Argumen rute untuk meneruskan pesan status sesi ke layar Masuk.
class LoginRouteArguments {
  const LoginRouteArguments({
    this.noticeMessage,
    this.fromSplash = false,
    this.transitionDuration,
  });

  final String? noticeMessage;
  final bool fromSplash;
  final Duration? transitionDuration;
}

/// Argumen rute untuk meneruskan hasil verifikasi sesi & cache profil ke Profil.
class ProfileRouteArguments {
  const ProfileRouteArguments({
    this.userEmail,
    this.initialProfile,
    this.isOffline = false,
    this.isVerifiedOnline = false,
    this.statusMessage,
    this.fromSplash = false,
    this.transitionDuration,
  });

  final String? userEmail;
  final UserProfile? initialProfile;
  final bool isOffline;
  final bool isVerifiedOnline;
  final String? statusMessage;
  final bool fromSplash;
  final Duration? transitionDuration;
}

/// Daftar nama route dan generator navigasi aplikasi Hakando.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String profile = '/profile';

  /// Memastikan setiap startup aplikasi maupun refresh browser selalu melewati
  /// `SplashView` terlebih dahulu untuk verifikasi token ke backend.
  static List<Route<dynamic>> onGenerateInitialRoutes(
    String initialRouteName,
  ) {
    return [
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: splash),
        builder: (_) => const SplashView(),
      ),
    ];
  }

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashView(),
        login: _buildLogin,
        profile: _buildProfile,
      };

  static Widget _buildLogin(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is LoginRouteArguments) {
      return LoginView(initialNotice: args.noticeMessage);
    }
    if (args is String && args.trim().isNotEmpty) {
      return LoginView(initialNotice: args);
    }
    return const LoginView();
  }

  static Widget _buildProfile(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ProfileRouteArguments) {
      return ProfileView(
        userEmail: args.userEmail,
        initialProfile: args.initialProfile,
        initialOffline: args.isOffline,
        initialVerifiedOnline: args.isVerifiedOnline,
        initialStatusMessage: args.statusMessage,
      );
    }
    if (args is StartupSessionResult) {
      return ProfileView(
        initialProfile: args.profile,
        initialOffline: args.isOffline,
        initialVerifiedOnline: args.isOnlineVerified,
        initialStatusMessage: args.message,
      );
    }
    final email = args is String ? args : null;
    return ProfileView(
      userEmail: email,
      initialVerifiedOnline: true,
    );
  }

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final builder = routes[settings.name];
    if (builder == null) return null;

    final args = settings.arguments;
    final fromSplash = (args is ProfileRouteArguments && args.fromSplash) ||
        (args is LoginRouteArguments && args.fromSplash);

    if (!fromSplash) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: builder,
      );
    }

    final customDuration = args is ProfileRouteArguments
        ? args.transitionDuration
        : (args is LoginRouteArguments ? args.transitionDuration : null);

    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration:
          customDuration ?? const Duration(milliseconds: 380),
      reverseTransitionDuration:
          customDuration ?? const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child;
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curve,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.985, end: 1.0).animate(curve),
            child: child,
          ),
        );
      },
    );
  }
}

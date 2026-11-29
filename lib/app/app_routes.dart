import 'package:flutter/material.dart';

import '../ui/features/auth/views/login_view.dart';
import '../ui/features/profile/views/profile_view.dart';
import '../ui/features/splash/views/splash_view.dart';

/// Daftar nama route dan generator navigasi aplikasi Hakando.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String profile = '/profile';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashView(),
        login: (_) => const LoginView(),
        profile: (context) {
          final email = ModalRoute.of(context)?.settings.arguments as String?;
          return ProfileView(userEmail: email);
        },
      };
}

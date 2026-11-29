import 'package:flutter/material.dart';

import '../ui/features/auth/views/login_view.dart';

/// Daftar nama route dan generator navigasi aplikasi Hakando.
abstract final class AppRoutes {
  static const String login = '/login';

  static Map<String, WidgetBuilder> get routes => {
        login: (_) => const LoginView(),
      };
}

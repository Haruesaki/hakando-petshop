import 'package:flutter/material.dart';

import '../ui/core/theme/app_theme.dart';
import 'app_routes.dart';

/// Root widget aplikasi mobile e-commerce petshop Hakando.
class HakandoApp extends StatelessWidget {
  const HakandoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hakando',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      onGenerateInitialRoutes: AppRoutes.onGenerateInitialRoutes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}

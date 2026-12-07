import 'package:flutter/material.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_theme.dart';

class PresentiaApp extends StatelessWidget {
  const PresentiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Présentia',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.login,
      routes: AppRoutes.routes,
    );
  }
}
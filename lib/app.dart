import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_theme.dart';
import 'package:presentia/services/auth_service.dart';

class PresentiaApp extends StatelessWidget {
  const PresentiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Session restaurée au lancement : on ouvre l'accueil du rôle.
    final auth = context.read<AuthService>();
    final depart = auth.estConnecte
        ? AppRoutes.accueilPour(auth.utilisateur!.role)
        : AppRoutes.login;

    return MaterialApp(
      title: 'Présentia',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: depart,
      routes: AppRoutes.routes,
    );
  }
}
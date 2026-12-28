import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_theme.dart';
import 'package:presentia/core/theme/mode_sombre.dart';
import 'package:presentia/services/auth_service.dart';

class PresentiaApp extends StatefulWidget {
  const PresentiaApp({super.key});

  @override
  State<PresentiaApp> createState() => _PresentiaAppState();
}

class _PresentiaAppState extends State<PresentiaApp> {
  @override
  void initState() {
    super.initState();
    ModeSombre.actif.addListener(_rafraichir);
  }

  @override
  void dispose() {
    ModeSombre.actif.removeListener(_rafraichir);
    super.dispose();
  }

  // Changement de thème : on redessine tous les écrans ouverts, sans perdre
  // la navigation ni les saisies.
  void _rafraichir() {
    void redessiner(Element e) {
      e.markNeedsBuild();
      e.visitChildren(redessiner);
    }

    setState(() {});
    (context as Element).visitChildren(redessiner);
  }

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
      theme: AppTheme.courant,
      initialRoute: depart,
      routes: AppRoutes.routes,
    );
  }
}
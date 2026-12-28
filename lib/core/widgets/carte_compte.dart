import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/services/auth_service.dart';

/// Carte du compte (nom, rôle, déconnexion) affichée au centre de l'écran.
/// Toucher à côté la ferme.
Future<void> montrerCompte(BuildContext context) async {
  final auth = context.read<AuthService>();
  final u = auth.utilisateur;
  final nom = u?.nomComplet ?? 'Mon compte';
  final role = switch (u?.role) {
    Role.admin => 'Administrateur',
    Role.enseignant => 'Enseignant',
    Role.etudiant => 'Étudiant',
    null => '',
  };
  final initiales = nom
      .split(' ')
      .where((m) => m.isNotEmpty)
      .take(2)
      .map((m) => m[0].toUpperCase())
      .join();

  final sortir = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fermer',
    barrierColor: const Color(0x59140B3C),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (ctx, _, __) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: CarteVerre(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Pulsation(child: Halo(texte: initiales)),
              const SizedBox(height: 14),
              Text(nom,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: C.texte,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(role, style: TextStyle(color: C.doux, fontSize: 13)),
              const SizedBox(height: 20),
              CustomButton(
                label: 'Se déconnecter',
                icon: Icons.logout,
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ]),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, animation, _, child) {
      final v = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
      return BackdropFilter(
        filter: ImageFilter.blur(
            sigmaX: 6 * animation.value, sigmaY: 6 * animation.value),
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.85, end: 1).animate(v),
            child: child,
          ),
        ),
      );
    },
  );

  if (sortir != true || !context.mounted) return;
  Navigator.of(context, rootNavigator: true)
      .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  auth.seDeconnecter();
}

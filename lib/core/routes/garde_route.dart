import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/core/widgets/app_bar_custom.dart';

/// Enveloppe un écran protégé :
/// - pas de session : retour à la connexion ;
/// - mauvais rôle : écran « Accès refusé » (l'écran n'est jamais construit) ;
/// - sinon : l'écran.
class GardeRoute extends StatelessWidget {
  const GardeRoute({super.key, required this.roles, required this.builder});

  final Set<Role> roles;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().utilisateur;

    if (user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.of(context, rootNavigator: true)
            .pushNamedAndRemoveUntil(AppRoutes.login, (r) => false);
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    if (!roles.contains(user.role)) {
      return Scaffold(
        appBar: const AppBarCustom(title: 'Accès refusé'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 56),
                const SizedBox(height: 12),
                const Text(
                  'Vous n’avez pas le droit d’ouvrir cet écran.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                CustomButton(
                  label: 'Retour à mon accueil',
                  fullWidth: false,
                  onPressed: () => Navigator.of(context, rootNavigator: true)
                      .pushNamedAndRemoveUntil(
                          AppRoutes.accueilPour(user.role), (r) => false),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return builder(context);
  }
}
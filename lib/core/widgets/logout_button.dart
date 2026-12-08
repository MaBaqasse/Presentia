import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/services/auth_service.dart';

/// Bouton de deconnexion (icone dans la barre de titre).
/// Exemple : AppBar(title: ..., actions: const [LogoutButton()])
/// Ou avec AppBarCustom : AppBarCustom(title: '...', showLogout: true)
/// Demande une confirmation, puis revient a l'ecran de connexion.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key, this.color});

  /// Couleur de l'icone (par defaut celle de la barre de titre).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.logout),
      tooltip: 'Se déconnecter',
      color: color,
      onPressed: () => confirmerDeconnexion(context),
    );
  }
}

/// Affiche la confirmation, puis deconnecte. Utilisable depuis n'importe
/// quel bouton ou menu : confirmerDeconnexion(context);
Future<void> confirmerDeconnexion(BuildContext context) async {
  final auth = context.read<AuthService>();
  final nom = auth.utilisateur?.nomComplet;

  final confirme = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Se déconnecter ?'),
      content: Text(nom == null
          ? 'Voulez-vous vraiment vous déconnecter ?'
          : 'Vous êtes connecté en tant que $nom.\n'
              'Voulez-vous vraiment vous déconnecter ?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.absent),
          child: const Text('Se déconnecter'),
        ),
      ],
    ),
  );

  if (confirme != true || !context.mounted) return;

  // rootNavigator : indispensable pour l'espace admin, dont chaque onglet a
  // son propre navigateur. Sans cela, on resterait dans l'onglet.
  Navigator.of(context, rootNavigator: true)
      .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  auth.seDeconnecter();
}
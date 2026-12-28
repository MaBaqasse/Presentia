import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/core/widgets/carte_compte.dart';
import 'package:presentia/services/auth_service.dart';

/// En-tête de l'espace administrateur : violet à bas arrondi,
/// titre aligné à gauche, sous-titre, et à droite (si showLogout: true) une
/// pastille avec les initiales de l'admin. Au clic : carte du compte.
/// Exemple : appBar: const AdminAppBar(title: 'Statistiques',
///   subtitle: 'Absences par module', showBackButton: false,
///   showLogout: true)
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdminAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBackButton = true,
    this.showLogout = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showBackButton;
  final bool showLogout;

  @override
  Size get preferredSize => const Size.fromHeight(EnTete.hauteur);

  String _initiales(String? nomComplet) {
    final mots = (nomComplet ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((m) => m.isNotEmpty)
        .toList();
    if (mots.isEmpty) return 'A';
    if (mots.length == 1) return mots.first[0].toUpperCase();
    return (mots.first[0] + mots.last[0]).toUpperCase();
  }

  Widget _menuProfil(BuildContext context) {
    final nom = context.read<AuthService>().utilisateur?.nomComplet;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Tooltip(
        message: 'Mon compte',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => montrerCompte(context),
          child: AvatarBlanc(_initiales(nom)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return EnTete(
      titre: title,
      sousTitre: subtitle,
      retour: showBackButton,
      actions: [
        ...?actions,
        if (showLogout) _menuProfil(context),
      ],
    );
  }
}

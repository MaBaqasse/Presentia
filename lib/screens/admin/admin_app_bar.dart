import 'package:flutter/material.dart';
import 'package:presentia/core/widgets/decor.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/widgets/logout_button.dart';
import 'package:presentia/services/auth_service.dart';

/// En-tête de l'espace administrateur : barre bleue unie (couleurs du thème),
/// titre aligné à gauche, sous-titre, et à droite (si showLogout: true) une
/// pastille avec les initiales de l'admin. Au clic : menu avec le nom, le rôle
/// et « Se déconnecter ».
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
  Size get preferredSize => const Size.fromHeight(76);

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

  Widget _menuProfil(BuildContext context, Color couleurTexte) {
    final nom = context.read<AuthService>().utilisateur?.nomComplet;

    return Padding(
      padding: const EdgeInsets.only(right: 16, left: 4),
      child: PopupMenuButton<String>(
        tooltip: 'Mon compte',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 8),
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        onSelected: (v) {
          if (v == 'logout') confirmerDeconnexion(context);
        },
        itemBuilder: (_) => [
          PopupMenuItem<String>(
            enabled: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nom ?? 'Administrateur',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Administrateur',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(height: 1),
          const PopupMenuItem<String>(
            value: 'logout',
            child: Row(
              children: [
                Icon(Icons.logout, size: 20, color: Colors.black87),
                SizedBox(width: 12),
                Text('Se déconnecter'),
              ],
            ),
          ),
        ],
        child: CircleAvatar(
          radius: 19,
          backgroundColor: couleurTexte.withValues(alpha: 0.18),
          child: Text(
            _initiales(nom),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: couleurTexte,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final couleurTexte =
        Theme.of(context).appBarTheme.foregroundColor ?? Colors.white;

    return AppBar(
      flexibleSpace: const DegradeEntete(),
      toolbarHeight: 76,
      centerTitle: false,
      automaticallyImplyLeading: showBackButton,
      titleSpacing: showBackButton ? 0 : 20,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: couleurTexte,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: couleurTexte.withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ),
      actions: [
        ...?actions,
        if (showLogout) _menuProfil(context, couleurTexte),
        if (!showLogout) const SizedBox(width: 8),
      ],
    );
  }
}
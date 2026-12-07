import 'package:flutter/material.dart';

/// En-tête de l'espace administrateur : barre bleue unie (couleurs du thème),
/// titre aligné à gauche, sous-titre, pastille admin à droite.
/// Exemple : appBar: const AdminAppBar(title: 'Statistiques',
///   subtitle: 'Absences par module', showBackButton: false)
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdminAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBackButton = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showBackButton;

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context) {
    final couleurTexte =
        Theme.of(context).appBarTheme.foregroundColor ?? Colors.white;

    return AppBar(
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
        Padding(
          padding: const EdgeInsets.only(right: 16, left: 8),
          child: CircleAvatar(
            radius: 19,
            backgroundColor: couleurTexte.withValues(alpha: 0.18),
            child: Icon(
              Icons.admin_panel_settings_outlined,
              size: 22,
              color: couleurTexte,
            ),
          ),
        ),
      ],
    );
  }
}
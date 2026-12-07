import 'package:flutter/material.dart';

/// Barre de titre bleue commune à tous les écrans.
/// Exemple : appBar: const AppBarCustom(title: 'Mes séances')
/// Options : actions (boutons à droite), showBackButton: false (sur les écrans
/// d'accueil de chaque rôle), bottom (onglets éventuels).
class AppBarCustom extends StatelessWidget implements PreferredSizeWidget {
  const AppBarCustom({
    super.key,
    required this.title,
    this.actions,
    this.showBackButton = true,
    this.bottom,
  });

  final String title;
  final List<Widget>? actions;
  final bool showBackButton;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      actions: actions,
      automaticallyImplyLeading: showBackButton,
      bottom: bottom,
    );
  }
}
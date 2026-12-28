import 'package:flutter/material.dart';
import 'package:presentia/core/widgets/decor.dart';
import 'package:presentia/core/widgets/logout_button.dart';

/// Barre de titre bleue commune à tous les écrans.
/// Exemple : appBar: const AppBarCustom(title: 'Mes séances')
/// Options :
/// - actions : boutons à droite de la barre ;
/// - showBackButton: false : sur les écrans d'accueil de chaque rôle ;
/// - showLogout: true : ajoute le bouton de déconnexion (écrans d'accueil) ;
/// - bottom : onglets éventuels.
/// Exemple d'écran d'accueil :
///   appBar: const AppBarCustom(
///     title: 'Mes séances',
///     showBackButton: false,
///     showLogout: true,
///   )
class AppBarCustom extends StatelessWidget implements PreferredSizeWidget {
  const AppBarCustom({
    super.key,
    required this.title,
    this.actions,
    this.showBackButton = true,
    this.showLogout = false,
    this.bottom,
  });

  final String title;
  final List<Widget>? actions;
  final bool showBackButton;
  final bool showLogout;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      flexibleSpace: const DegradeEntete(),
      title: Text(title),
      actions: [...?actions, if (showLogout) const LogoutButton()],
      automaticallyImplyLeading: showBackButton,
      bottom: bottom,
    );
  }
}
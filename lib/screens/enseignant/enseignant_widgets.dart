import 'package:flutter/material.dart';
import 'package:presentia/core/widgets/vide_view.dart';
import 'package:presentia/core/theme/app_colors.dart';

/// Limite la largeur du contenu sur grand écran.
class Largeur extends StatelessWidget {
  const Largeur({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640), child: child),
      );
}

/// Liste vide : reprend le widget commun de P1.
class EtatVide extends StatelessWidget {
  const EtatVide(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => VideView(message: message);
}

TextStyle get styleTitre =>
    TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark);
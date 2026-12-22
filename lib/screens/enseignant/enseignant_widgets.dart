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

/// Pastille ronde avec des initiales ou une icône.
class Pastille extends StatelessWidget {
  const Pastille({super.key, this.texte, this.icone});
  final String? texte;
  final IconData? icone;
  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: 22,
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        foregroundColor: AppColors.primary,
        child: icone != null
            ? Icon(icone)
            : Text(texte ?? '',
                style: const TextStyle(fontWeight: FontWeight.bold)),
      );
}

/// Liste vide : reprend le widget commun de P1.
class EtatVide extends StatelessWidget {
  const EtatVide(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => VideView(message: message);
}

const styleTitre =
    TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark);
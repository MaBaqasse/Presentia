import 'package:flutter/material.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';

/// En-tête de l'espace enseignant.
class EnseignantAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EnseignantAppBar({
    super.key,
    required this.titre,
    required this.sousTitre,
  });

  final String titre;
  final String sousTitre;

  @override
  Size get preferredSize => const Size.fromHeight(EnTete.hauteur);

  @override
  Widget build(BuildContext context) =>
      EnTete(titre: titre, sousTitre: sousTitre);
}

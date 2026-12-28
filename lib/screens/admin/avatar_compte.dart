import 'package:flutter/material.dart';
import 'package:presentia/core/widgets/design.dart';

import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/admin/photo_cache.dart';

/// Avatar d'un compte : photo du visage si elle existe, sinon initiales.
/// Anneau coloré, et petit badge vert pour les étudiants avec visage enregistré.
class AvatarCompte extends StatelessWidget {
  const AvatarCompte({
    super.key,
    required this.utilisateur,
    required this.initiales,
    required this.couleur,
    this.radius = 28,
  });

  final Utilisateur utilisateur;
  final String initiales;
  final Color couleur;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final photo = PhotoCache.de(utilisateur.id);
    final badge =
        utilisateur.role == Role.etudiant && utilisateur.visageEnregistre;

    return SizedBox(
      width: radius * 2 + 6,
      height: radius * 2 + 6,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [couleur, couleur.withValues(alpha: 0.35)],
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: C.carte,
              ),
              child: CircleAvatar(
                radius: radius,
                backgroundColor: couleur.withValues(alpha: 0.12),
                backgroundImage: photo != null ? MemoryImage(photo) : null,
                child: photo == null
                    ? Text(
                        initiales,
                        style: TextStyle(
                          fontSize: radius * 0.7,
                          fontWeight: FontWeight.w700,
                          color: couleur,
                        ),
                      )
                    : null,
              ),
            ),
          ),
          if (badge)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.present,
                  shape: BoxShape.circle,
                  border: Border.all(color: C.carte, width: 2),
                ),
                child: const Icon(Icons.face, size: 12, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
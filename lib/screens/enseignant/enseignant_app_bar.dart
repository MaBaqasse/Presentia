import 'package:flutter/material.dart';
import 'package:presentia/core/widgets/decor.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/services/auth_service.dart';

/// En-tête de l'espace enseignant, sur le modèle de celui de l'admin.
class EnseignantAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EnseignantAppBar({
    super.key,
    required this.titre,
    required this.sousTitre,
    this.avecCompte = false,
  });

  final String titre;
  final String sousTitre;
  final bool avecCompte;

  @override
  Size get preferredSize => const Size.fromHeight(88);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      flexibleSpace: const DegradeEntete(),
      toolbarHeight: 88,
      centerTitle: false,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(sousTitre,
              style: const TextStyle(fontSize: 14, color: Colors.white70)),
        ],
      ),
      actions: [if (avecCompte) const _MenuCompte()],
    );
  }
}

class _MenuCompte extends StatelessWidget {
  const _MenuCompte();

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final nom = auth.utilisateur?.nom ?? 'Haddad';
    final prenom = auth.utilisateur?.prenom ?? 'Rachid';
    final texte = Theme.of(context).colorScheme.onSurface;

    return PopupMenuButton<String>(
      tooltip: 'Mon compte',
      position: PopupMenuPosition.under,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      constraints: const BoxConstraints(minWidth: 220),
      onSelected: (_) {
        Navigator.of(context, rootNavigator: true)
            .pushNamedAndRemoveUntil(AppRoutes.login, (r) => false);
        auth.seDeconnecter();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$nom $prenom',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: texte)),
              const SizedBox(height: 4),
              const Text('Enseignant',
                  style: TextStyle(color: AppColors.neutral)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'sortir',
          child: Row(children: [
            Icon(Icons.logout, color: texte),
            const SizedBox(width: 16),
            Text('Se déconnecter',
                style:
                    TextStyle(fontWeight: FontWeight.w600, color: texte)),
          ]),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(right: 20),
        child: CircleAvatar(
          radius: 24,
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF5B21B6),
          child: Text('${nom[0]}${prenom[0]}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
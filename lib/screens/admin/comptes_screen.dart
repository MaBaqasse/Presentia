import 'package:flutter/material.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/theme/app_theme.dart';
import 'package:presentia/core/widgets/status_chip.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';
import 'package:presentia/screens/admin/avatar_compte.dart';

/// Écran 2 : Gestion des comptes (espace administrateur).
/// Semaine 1 : données factices (MockData). Semaine 2 : Firestore + API comptes.py.
/// Le style (cartes, champs, boutons, boîtes de dialogue) vient du thème.
class ComptesScreen extends StatefulWidget {
  const ComptesScreen({super.key});

  @override
  State<ComptesScreen> createState() => _ComptesScreenState();
}

class _ComptesScreenState extends State<ComptesScreen> {
  final List<Utilisateur> _comptes =
      MockData.utilisateurs.where((u) => u.role != Role.admin).toList();

  Role _onglet = Role.etudiant;
  String _recherche = '';

  int _nombre(Role r) => _comptes.where((u) => u.role == r).length;

  List<Utilisateur> get _affiches {
    final q = _recherche.trim().toLowerCase();
    return _comptes.where((u) {
      if (u.role != _onglet) return false;
      if (q.isEmpty) return true;
      return u.nom.toLowerCase().contains(q) ||
          u.prenom.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q);
    }).toList();
  }

  String _nomGroupe(String? groupeId) {
    for (final g in MockData.groupes) {
      if (g.id == groupeId) return g.nom;
    }
    return '';
  }

  String _initiales(Utilisateur u) {
    final p = u.prenom.isNotEmpty ? u.prenom[0] : '';
    final n = u.nom.isNotEmpty ? u.nom[0] : '';
    return (p + n).toUpperCase();
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _creer() async {
    final resultat = await Navigator.pushNamed(context, AppRoutes.compteForm);
    if (!mounted) return;
    if (resultat is Utilisateur) {
      setState(() {
        _comptes.add(resultat);
        _onglet = resultat.role;
      });
      _message('Compte créé : ${resultat.email}');
    }
  }

  Future<void> _modifier(Utilisateur u) async {
    final resultat = await Navigator.pushNamed(
      context,
      AppRoutes.compteForm,
      arguments: u,
    );
    if (!mounted) return;
    if (resultat is Utilisateur) {
      setState(() {
        final i = _comptes.indexWhere((c) => c.id == resultat.id);
        if (i != -1) _comptes[i] = resultat;
      });
      _message('Compte modifié');
    }
  }

  Future<void> _basculerActif(Utilisateur u) async {
    final desactiver = u.actif;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text(desactiver ? 'Désactiver le compte ?' : 'Réactiver le compte ?'),
        content: Text(
          desactiver
              ? '${u.nomComplet} ne pourra plus se connecter.'
              : '${u.nomComplet} pourra de nouveau se connecter.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: desactiver
                ? TextButton.styleFrom(foregroundColor: AppColors.absent)
                : null,
            child: Text(desactiver ? 'Désactiver' : 'Réactiver'),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;
    setState(() {
      final i = _comptes.indexWhere((c) => c.id == u.id);
      if (i != -1) _comptes[i] = u.copyWith(actif: !u.actif);
    });
    _message(desactiver ? 'Compte désactivé' : 'Compte réactivé');
  }

  @override
  Widget build(BuildContext context) {
    final liste = _affiches;

    return Scaffold(
      appBar: const AdminAppBar(
        title: 'Gestion des comptes',
        subtitle: 'Étudiants et enseignants',
        showBackButton: false,
        showLogout: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _creer,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nouveau compte'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: TextField(
                onChanged: (v) => setState(() => _recherche = v),
                decoration: const InputDecoration(
                  hintText: 'Rechercher un nom ou un e-mail',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Row(
                  children: [
                    _onglet_(Role.etudiant, 'Étudiants'),
                    _onglet_(Role.enseignant, 'Enseignants'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: liste.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off,
                              size: 56,
                              color: AppColors.neutral.withValues(alpha: 0.6)),
                          const SizedBox(height: 8),
                          const Text('Aucun utilisateur trouvé',
                              style: TextStyle(color: AppColors.neutral)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: liste.length,
                      itemBuilder: (context, i) => _carte(liste[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _onglet_(Role role, String label) {
    final actif = _onglet == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _onglet = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: actif ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppTheme.radius - 4),
          ),
          alignment: Alignment.center,
          child: Text(
            '$label (${_nombre(role)})',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: actif ? Colors.white : AppColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }

  /// Une ligne du menu : icône dans une pastille teintée + texte.
  PopupMenuItem<String> _itemMenu({
    required String value,
    required IconData icone,
    required String texte,
    required Color couleur,
  }) {
    return PopupMenuItem<String>(
      value: value,
      height: 48,
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: couleur.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icone, size: 18, color: couleur),
          ),
          const SizedBox(width: 12),
          Text(
            texte,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: couleur == AppColors.primary
                  ? AppColors.primaryDark
                  : couleur,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuActions(Utilisateur u) {
    return PopupMenuButton<String>(
      tooltip: 'Actions',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: Colors.black26,
      constraints: const BoxConstraints(minWidth: 190),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      icon: const Icon(Icons.more_vert, color: AppColors.neutral),
      onSelected: (v) {
        if (v == 'modifier') _modifier(u);
        if (v == 'actif') _basculerActif(u);
      },
      itemBuilder: (_) => [
        _itemMenu(
          value: 'modifier',
          icone: Icons.edit_outlined,
          texte: 'Modifier',
          couleur: AppColors.primary,
        ),
        const PopupMenuDivider(height: 1),
        _itemMenu(
          value: 'actif',
          icone: u.actif ? Icons.block : Icons.check_circle_outline,
          texte: u.actif ? 'Désactiver' : 'Réactiver',
          couleur: u.actif ? AppColors.absent : AppColors.present,
        ),
      ],
    );
  }

  /// Pastille « Visage » / « Sans photo » pour les étudiants.
  Widget _pastilleVisage(Utilisateur u) {
    final ok = u.visageEnregistre;
    final couleur = ok ? AppColors.present : AppColors.neutral;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ok ? Icons.face : Icons.no_photography_outlined,
              size: 14, color: couleur),
          const SizedBox(width: 4),
          Text(
            ok ? 'Visage' : 'Sans photo',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: couleur),
          ),
        ],
      ),
    );
  }

  Widget _carte(Utilisateur u) {
    final couleur = u.actif ? AppColors.primary : AppColors.neutral;

    // Card prend son style (forme, ombre, couleur) dans AppTheme.cardTheme.
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Row(
          children: [
            AvatarCompte(
              utilisateur: u,
              initiales: _initiales(u),
              couleur: couleur,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    u.nomComplet,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: u.actif ? AppColors.primaryDark : AppColors.neutral,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    u.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.neutral),
                  ),
                  if (u.role == Role.etudiant && u.groupeId != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Groupe ${_nomGroupe(u.groupeId)}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.neutral),
                      ),
                    ),
                  if (u.role == Role.etudiant)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: _pastilleVisage(u),
                    ),
                  if (!u.actif)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: StatusChip(
                          type: StatusType.neutral, label: 'Désactivé'),
                    ),
                ],
              ),
            ),
            _menuActions(u),
          ],
        ),
      ),
    );
  }
}
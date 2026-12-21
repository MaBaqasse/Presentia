import 'package:flutter/material.dart';

import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/theme/app_theme.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/widgets/status_chip.dart';
import 'package:presentia/core/widgets/vide_view.dart';
import 'package:presentia/models/groupe.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';
import 'package:presentia/screens/admin/avatar_compte.dart';
import 'package:presentia/screens/admin/dialogue_mot_de_passe.dart';
import 'package:presentia/services/comptes_api.dart';
import 'package:presentia/services/firestore_service.dart';

/// Écran 2 : Gestion des comptes (espace administrateur).
/// Liste lue en direct depuis Firestore ; création, activation et mot de
/// passe passent par l'API comptes.py.
class ComptesScreen extends StatefulWidget {
  const ComptesScreen({super.key});

  @override
  State<ComptesScreen> createState() => _ComptesScreenState();
}

class _ComptesScreenState extends State<ComptesScreen> {
  // Non final : « Réessayer » recrée le flux après une erreur.
  late Stream<List<Utilisateur>> _flux = FirestoreService.utilisateurs();
  List<Groupe> _groupes = [];

  Role _onglet = Role.etudiant;
  String _recherche = '';

  @override
  void initState() {
    super.initState();
    _chargerGroupes();
  }

  Future<void> _chargerGroupes() async {
    try {
      final g = await FirestoreService.groupes();
      if (!mounted) return;
      setState(() => _groupes = g);
    } catch (_) {
      // Sans groupes, on affiche simplement l'identifiant.
    }
  }

  int _nombre(List<Utilisateur> comptes, Role r) =>
      comptes.where((u) => u.role == r).length;

  List<Utilisateur> _affiches(List<Utilisateur> comptes) {
    final q = _recherche.trim().toLowerCase();
    return comptes.where((u) {
      if (u.role != _onglet) return false;
      if (q.isEmpty) return true;
      return u.nom.toLowerCase().contains(q) ||
          u.prenom.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q);
    }).toList();
  }

  String _nomGroupe(String? groupeId) {
    for (final g in _groupes) {
      if (g.id == groupeId) return g.nom;
    }
    return groupeId ?? '';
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

  /// Texte lisible pour une erreur : le message de l'API comptes tel quel,
  /// sinon le message traduit par messageErreur (jamais le texte brut).
  String _texteErreur(Object e) =>
      e is ComptesException ? e.message : messageErreur(e);

  Future<void> _creer() async {
    final resultat = await Navigator.pushNamed(context, AppRoutes.compteForm);
    if (!mounted) return;
    setState(() {});
    if (resultat is Utilisateur) {
      setState(() => _onglet = resultat.role);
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
    setState(() {});
    if (resultat is Utilisateur) _message('Compte modifié');
  }

  Future<void> _basculerActif(Utilisateur u) async {
    final desactiver = u.actif;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
            desactiver ? 'Désactiver le compte ?' : 'Réactiver le compte ?'),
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
    try {
      if (desactiver) {
        await ComptesApi.desactiver(u.id);
      } else {
        await ComptesApi.reactiver(u.id);
      }
    } catch (e) {
      if (!mounted) return;
      _message(_texteErreur(e));
      return;
    }
    if (!mounted) return;
    // La liste se met à jour toute seule : l'API écrit `actif` dans Firestore.
    _message(desactiver ? 'Compte désactivé' : 'Compte réactivé');
  }

  Future<void> _reinitialiser(Utilisateur u) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Réinitialiser le mot de passe ?'),
        content:
            Text('Un nouveau mot de passe sera généré pour ${u.nomComplet}.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Réinitialiser')),
        ],
      ),
    );
    if (confirme != true || !mounted) return;
    try {
      final mdp = await ComptesApi.reinitialiser(u.id);
      if (!mounted) return;
      await afficherMotDePasse(context,
          titre: 'Nouveau mot de passe', email: u.email, motDePasse: mdp);
    } catch (e) {
      if (!mounted) return;
      _message(_texteErreur(e));
    }
  }

  @override
  Widget build(BuildContext context) {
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
        child: StreamBuilder<List<Utilisateur>>(
          stream: _flux,
          builder: (context, snap) {
            if (snap.hasError) {
              return ErreurView(
                erreur: snap.error!,
                onRetry: () =>
                    setState(() => _flux = FirestoreService.utilisateurs()),
              );
            }
            if (!snap.hasData) {
              return const ChargementView();
            }
            final comptes =
                snap.data!.where((u) => u.role != Role.admin).toList();
            return _contenu(comptes);
          },
        ),
      ),
    );
  }

  String _messageVide() {
    if (_recherche.trim().isNotEmpty) return 'Aucun utilisateur trouvé';
    return _onglet == Role.etudiant
        ? 'Aucun étudiant pour le moment.\nAppuyez sur « Nouveau compte ».'
        : 'Aucun enseignant pour le moment.\nAppuyez sur « Nouveau compte ».';
  }

  Widget _contenu(List<Utilisateur> comptes) {
    final liste = _affiches(comptes);

    return Column(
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
                _onglet_(Role.etudiant, 'Étudiants', comptes),
                _onglet_(Role.enseignant, 'Enseignants', comptes),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: liste.isEmpty
              ? VideView(message: _messageVide())
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: liste.length,
                  itemBuilder: (context, i) => _carte(liste[i]),
                ),
        ),
      ],
    );
  }

  Widget _onglet_(Role role, String label, List<Utilisateur> comptes) {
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
            '$label (${_nombre(comptes, role)})',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: actif ? Colors.white : AppColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }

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
        if (v == 'reinit') _reinitialiser(u);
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
          value: 'reinit',
          icone: Icons.lock_reset,
          texte: 'Réinitialiser le mot de passe',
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
                      color:
                          u.actif ? AppColors.primaryDark : AppColors.neutral,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    u.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.neutral),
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
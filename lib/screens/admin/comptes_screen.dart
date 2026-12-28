import 'package:flutter/material.dart';

import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/design.dart';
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

  /// Compte dont la carte est dépliée.
  String? _ouvert;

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
      floatingActionButton: Flottant(
        child: FloatingActionButton.extended(
          onPressed: _creer,
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Nouveau compte'),
        ),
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

  /// Grande tuile qui sert aussi à choisir la liste affichée.
  Widget _tuileRole(Role role, String titre, IconData icone, int nombre,
      String detail) {
    final choisie = _onglet == role;
    final texte = choisie ? Colors.white : C.violetFonce;
    return Expanded(
      child: Semantics(
        button: true,
        selected: choisie,
        child: GestureDetector(
          onTap: () => setState(() {
            _onglet = role;
            _ouvert = null;
          }),
          child: AnimatedScale(
            scale: choisie ? 1 : 0.94,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: choisie
                    ? degradeBouton
                    : LinearGradient(colors: [C.carte, C.carte]),
                borderRadius: BorderRadius.circular(24),
                boxShadow: ombreCarte,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(icone, color: texte, size: 22),
                    const Spacer(),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: nombre.toDouble()),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => Text('${v.round()}',
                          style: TextStyle(
                              color: texte,
                              fontSize: 28,
                              fontWeight: FontWeight.w800)),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text(titre,
                      style: TextStyle(
                          color: texte,
                          fontSize: 14,
                          fontWeight: FontWeight.w800)),
                  Text(detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: choisie ? const Color(0xCCFFFFFF) : C.doux,
                          fontSize: 11)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenu(List<Utilisateur> comptes) {
    final liste = _affiches(comptes);
    final visages = comptes
        .where((u) => u.role == Role.etudiant && u.visageEnregistre)
        .length;
    final actifs =
        comptes.where((u) => u.role == Role.enseignant && u.actif).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Entree(
            child: Row(children: [
              _tuileRole(
                  Role.etudiant,
                  'Étudiants',
                  Icons.school_outlined,
                  _nombre(comptes, Role.etudiant),
                  '$visages avec photo'),
              const SizedBox(width: 10),
              _tuileRole(
                  Role.enseignant,
                  'Enseignants',
                  Icons.co_present_outlined,
                  _nombre(comptes, Role.enseignant),
                  '$actifs actifs'),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Entree(
            rang: 1,
            child: TextField(
              onChanged: (v) => setState(() => _recherche = v),
              decoration: const InputDecoration(
                hintText: 'Rechercher un nom ou un e-mail',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
        ),
        Expanded(
          child: liste.isEmpty
              ? VideView(message: _messageVide())
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: liste.length,
                  itemBuilder: (context, i) => Entree(
                    key: ValueKey(liste[i].id),
                    rang: i,
                    child: _carte(liste[i]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _action(IconData icone, String texte, Color couleur,
          VoidCallback onTap) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, size: 20, color: couleur),
              ),
              const SizedBox(height: 4),
              Text(texte,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: couleur,
                      fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      );

  /// Carte courte ; on la touche pour voir le détail et les actions.
  Widget _carte(Utilisateur u) {
    final ouverte = _ouvert == u.id;
    final couleur = u.actif ? AppColors.primary : AppColors.neutral;
    final detail = u.role == Role.etudiant && u.groupeId != null
        ? 'Groupe ${_nomGroupe(u.groupeId)}'
        : u.email;

    return CarteVerre(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => setState(() => _ouvert = ouverte ? null : u.id),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Row(children: [
                AvatarCompte(
                  utilisateur: u,
                  initiales: _initiales(u),
                  couleur: couleur,
                  radius: 21,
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
                          fontWeight: FontWeight.w800,
                          color: u.actif ? C.texte : C.doux,
                        ),
                      ),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: C.doux),
                      ),
                    ],
                  ),
                ),
                if (!u.actif)
                  const StatusChip(
                      type: StatusType.neutral, label: 'Désactivé'),
                AnimatedRotation(
                  turns: ouverte ? 0.5 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Icon(Icons.expand_more, color: C.violetFonce),
                ),
              ]),
              if (ouverte) ...[
                const SizedBox(height: 10),
                Text(u.email,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: C.doux)),
                if (u.role == Role.etudiant) ...[
                  const SizedBox(height: 6),
                  Puce(
                    u.visageEnregistre ? 'Visage enregistré' : 'Sans photo',
                    icone: u.visageEnregistre
                        ? Icons.face
                        : Icons.no_photography_outlined,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _action(Icons.edit_outlined, 'Modifier',
                          C.violetFonce, () => _modifier(u)),
                      _action(Icons.lock_reset, 'Mot de passe',
                          C.violetFonce, () => _reinitialiser(u)),
                      _action(
                          u.actif
                              ? Icons.block
                              : Icons.check_circle_outline,
                          u.actif ? 'Désactiver' : 'Réactiver',
                          u.actif ? AppColors.absent : AppColors.present,
                          () => _basculerActif(u)),
                    ]),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

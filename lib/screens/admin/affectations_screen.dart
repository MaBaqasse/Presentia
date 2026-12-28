import 'dart:async';

import 'package:flutter/material.dart';

import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/widgets/vide_view.dart';
import 'package:presentia/models/affectation.dart';
import 'package:presentia/models/groupe.dart';
import 'package:presentia/models/module.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';
import 'package:presentia/services/firestore_service.dart';

/// Écran 4 : Affectations enseignant ↔ module ↔ groupe (Firestore).
class AffectationsScreen extends StatefulWidget {
  const AffectationsScreen({super.key});

  @override
  State<AffectationsScreen> createState() => _AffectationsScreenState();
}

class _AffectationsScreenState extends State<AffectationsScreen> {
  // Enseignants actifs : uniquement pour le menu déroulant.
  List<Utilisateur> _enseignants = [];
  // Tous les enseignants (actifs ou non) : pour afficher les noms.
  List<Utilisateur> _tousEnseignants = [];
  List<Module> _modules = [];
  List<Groupe> _groupes = [];
  bool _chargement = true;
  Object? _erreur;

  // Non final : « Réessayer » recrée le flux après une erreur.
  late Stream<List<Affectation>> _flux = FirestoreService.affectations();
  StreamSubscription<List<Utilisateur>>? _abonnementEnseignants;

  String? _enseignantId;
  String? _moduleId;
  String? _groupeId;
  int _reinit = 0;
  bool _envoi = false;

  /// Vue affichée : la liste ou le formulaire.
  bool _nouvelle = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _abonnementEnseignants?.cancel();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final modules = await FirestoreService.modules();
      final groupes = await FirestoreService.groupes();
      if (!mounted) return;
      setState(() {
        _modules = modules;
        _groupes = groupes;
      });

      // Les enseignants sont suivis en direct : un compte créé pendant que
      // l'écran est ouvert apparaît tout de suite dans le menu.
      await _abonnementEnseignants?.cancel();
      final premier = Completer<void>();
      _abonnementEnseignants = FirestoreService.utilisateurs().listen(
        (utilisateurs) {
          if (!mounted) return;
          setState(() {
            _tousEnseignants = utilisateurs
                .where((u) => u.role == Role.enseignant)
                .toList();
            _enseignants =
                _tousEnseignants.where((u) => u.actif).toList();
            // Si l'enseignant choisi disparaît (désactivé), on vide le choix.
            if (_enseignantId != null &&
                !_enseignants.any((u) => u.id == _enseignantId)) {
              _enseignantId = null;
              _reinit++;
            }
          });
          if (!premier.isCompleted) premier.complete();
        },
        onError: (Object e) {
          if (!premier.isCompleted) premier.completeError(e);
        },
      );
      await premier.future;
      if (!mounted) return;
      setState(() => _chargement = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e;
        _chargement = false;
      });
    }
  }

  /// Nom affiché : cherche parmi tous les enseignants, même désactivés.
  String _nomEnseignant(String id) {
    for (final u in _tousEnseignants) {
      if (u.id == id) {
        return u.actif ? u.nomComplet : '${u.nomComplet} (désactivé)';
      }
    }
    return id;
  }

  String _nomModule(String id) {
    for (final m in _modules) {
      if (m.id == id) return m.nom;
    }
    return id;
  }

  String _nomGroupe(String id) {
    for (final g in _groupes) {
      if (g.id == id) return g.nom;
    }
    return id;
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _affecter() async {
    if (_envoi) return;
    if (_enseignantId == null || _moduleId == null || _groupeId == null) {
      _message('Choisissez un enseignant, un module et un groupe.');
      return;
    }
    setState(() => _envoi = true);
    try {
      final ajoutee = await FirestoreService.ajouterAffectation(
        Affectation(
          id: '',
          enseignantId: _enseignantId!,
          moduleId: _moduleId!,
          groupeId: _groupeId!,
        ),
      );
      if (!mounted) return;
      if (!ajoutee) {
        setState(() => _envoi = false);
        _message('Ce module a déjà un enseignant pour ce groupe.');
        return;
      }
      setState(() {
        _envoi = false;
        _enseignantId = null;
        _moduleId = null;
        _groupeId = null;
        _reinit++;
        _nouvelle = false;
      });
      _message('Affectation ajoutée');
    } catch (e) {
      if (!mounted) return;
      setState(() => _envoi = false);
      _message(messageErreur(e));
    }
  }

  Future<void> _supprimer(Affectation a) async {
    try {
      await FirestoreService.supprimerAffectation(a.id);
      if (!mounted) return;
      _message('Affectation supprimée');
    } catch (e) {
      if (!mounted) return;
      _message(messageErreur(e));
    }
  }

  /// Listes vides qui empêchent de créer une affectation.
  List<String> _manques() => [
        if (_enseignants.isEmpty) 'enseignant actif',
        if (_modules.isEmpty) 'module',
        if (_groupes.isEmpty) 'groupe',
      ];

  Widget _formulaire() {
    return CarteVerre(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.add_task, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'Nouvelle affectation',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: ValueKey('ens$_reinit'),
              isExpanded: true,
              initialValue: _enseignantId,
              decoration: const InputDecoration(
                labelText: 'Enseignant',
                prefixIcon: Icon(Icons.person_outline),
              ),
              items: [
                for (final u in _enseignants)
                  DropdownMenuItem(value: u.id, child: Text(u.nomComplet)),
              ],
              onChanged: (v) => _enseignantId = v,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('mod$_reinit'),
              isExpanded: true,
              initialValue: _moduleId,
              decoration: const InputDecoration(
                labelText: 'Module',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              items: [
                for (final m in _modules)
                  DropdownMenuItem(value: m.id, child: Text(m.nom)),
              ],
              onChanged: (v) => _moduleId = v,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('grp$_reinit'),
              isExpanded: true,
              initialValue: _groupeId,
              decoration: const InputDecoration(
                labelText: 'Groupe',
                prefixIcon: Icon(Icons.groups_outlined),
              ),
              items: [
                for (final g in _groupes)
                  DropdownMenuItem(value: g.id, child: Text(g.nom)),
              ],
              onChanged: (v) => _groupeId = v,
            ),
            if (_manques().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Impossible d’affecter : aucun ${_manques().join(', aucun ')} '
                'disponible.',
                style: TextStyle(fontSize: 13, color: AppColors.pending),
              ),
            ],
            const SizedBox(height: 16),
            CustomButton(
              label: _envoi ? 'Enregistrement…' : 'Affecter',
              onPressed: _affecter,
            ),
          ],
        ),
      ),
    );
  }

  Widget _liste(List<Affectation> affectations) {
    if (affectations.isEmpty) {
      return const VideView(
        message: 'Aucune affectation pour le moment.',
        icone: Icons.assignment_outlined,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: affectations.length,
      itemBuilder: (context, i) {
        final a = affectations[i];
        return Entree(
          key: ValueKey(a.id),
          rang: i,
          child: CarteVerre(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(children: [
              const Halo(icone: Icons.menu_book_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_nomModule(a.moduleId),
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: C.texte)),
                    const SizedBox(height: 2),
                    Text(_nomEnseignant(a.enseignantId),
                        style: TextStyle(fontSize: 12, color: C.doux)),
                    const SizedBox(height: 6),
                    Puce('Groupe ${_nomGroupe(a.groupeId)}',
                        icone: Icons.groups_outlined),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Supprimer',
                icon: Icon(Icons.delete_outline, color: C.violetFonce),
                onPressed: () => _supprimer(a),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _contenu(AsyncSnapshot<List<Affectation>> snap) {
    final nombre = snap.data?.length;
    final Widget vue;
    if (_nouvelle) {
      vue = ListView(
        key: const ValueKey('nouvelle'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [Entree(child: _formulaire())],
      );
    } else if (snap.hasError) {
      vue = ErreurView(
        key: const ValueKey('erreur'),
        erreur: snap.error!,
        onRetry: () =>
            setState(() => _flux = FirestoreService.affectations()),
      );
    } else if (!snap.hasData) {
      vue = const ChargementView(key: ValueKey('attente'));
    } else {
      vue = KeyedSubtree(
          key: const ValueKey('liste'), child: _liste(snap.data!));
    }

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: SegmentGlissant<bool>(
          plein: true,
          segments: [
            Segment(
                false,
                nombre == null ? 'Affectations' : 'Affectations ($nombre)',
                Icons.list_alt),
            const Segment(true, 'Nouvelle', Icons.add_circle_outline),
          ],
          valeur: _nouvelle,
          onChanged: (v) => setState(() => _nouvelle = v),
        ),
      ),
      Expanded(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.12, 0), end: Offset.zero)
                  .animate(a),
              child: child,
            ),
          ),
          child: vue,
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AdminAppBar(
        title: 'Affectations',
        subtitle: 'Enseignant, module et groupe',
        showBackButton: false,
        showLogout: true,
      ),
      body: SafeArea(
        child: _chargement
            ? const ChargementView()
            : _erreur != null
                ? ErreurView(erreur: _erreur!, onRetry: _charger)
                : StreamBuilder<List<Affectation>>(
                    stream: _flux,
                    builder: (context, snap) => _contenu(snap),
                  ),
      ),
    );
  }
}

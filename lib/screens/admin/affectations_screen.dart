import 'dart:async';

import 'package:flutter/material.dart';

import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/custom_button.dart';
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
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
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
                style: const TextStyle(fontSize: 13, color: AppColors.pending),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Affectations existantes',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${affectations.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (affectations.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: VideView(
              message: 'Aucune affectation pour le moment.',
              icone: Icons.assignment_outlined,
            ),
          ),
        for (final a in affectations)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: const Icon(Icons.menu_book_outlined,
                    color: AppColors.primary),
              ),
              title: Text(
                _nomModule(a.moduleId),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
              subtitle: Text(
                '${_nomEnseignant(a.enseignantId)}\nGroupe ${_nomGroupe(a.groupeId)}',
              ),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: 'Supprimer',
                icon: const Icon(Icons.delete_outline, color: AppColors.absent),
                onPressed: () => _supprimer(a),
              ),
            ),
          ),
      ],
    );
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
                : ListView(
                    padding: const EdgeInsets.all(16),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      _formulaire(),
                      const SizedBox(height: 24),
                      StreamBuilder<List<Affectation>>(
                        stream: _flux,
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return ErreurView(
                              erreur: snap.error!,
                              onRetry: () => setState(() =>
                                  _flux = FirestoreService.affectations()),
                            );
                          }
                          if (!snap.hasData) {
                            return const Padding(
                              padding: EdgeInsets.all(32),
                              child: ChargementView(),
                            );
                          }
                          return _liste(snap.data!);
                        },
                      ),
                    ],
                  ),
      ),
    );
  }
}
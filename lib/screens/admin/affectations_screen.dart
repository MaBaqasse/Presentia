import 'dart:async';

import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';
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
  String? _erreur;

  late final Stream<List<Affectation>> _flux = FirestoreService.affectations();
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
        onError: (_) {
          if (!premier.isCompleted) premier.completeError('erreur');
        },
      );
      await premier.future;
      if (!mounted) return;
      setState(() => _chargement = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erreur = 'Impossible de lire Firestore';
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
    } catch (_) {
      if (!mounted) return;
      setState(() => _envoi = false);
      _message("Échec de l'enregistrement");
    }
  }

  Future<void> _supprimer(Affectation a) async {
    try {
      await FirestoreService.supprimerAffectation(a.id);
      if (!mounted) return;
      _message('Affectation supprimée');
    } catch (_) {
      if (!mounted) return;
      _message('Échec de la suppression');
    }
  }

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
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.assignment_outlined,
                      size: 52,
                      color: AppColors.neutral.withValues(alpha: 0.6)),
                  const SizedBox(height: 8),
                  const Text('Aucune affectation pour le moment.',
                      style: TextStyle(color: AppColors.neutral)),
                ],
              ),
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
            ? const Center(child: CircularProgressIndicator())
            : _erreur != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_erreur!),
                        const SizedBox(height: 8),
                        TextButton(
                            onPressed: _charger, child: const Text('Réessayer')),
                      ],
                    ),
                  )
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
                            return const Text(
                                'Impossible de lire les affectations');
                          }
                          if (!snap.hasData) {
                            return const Center(
                                child: CircularProgressIndicator());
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
import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/affectation.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';

/// Écran 4 : Affectations enseignant ↔ module ↔ groupe.
/// Semaine 1 : liste locale (MockData). Semaine 2 : Firestore.
class AffectationsScreen extends StatefulWidget {
  const AffectationsScreen({super.key});

  @override
  State<AffectationsScreen> createState() => _AffectationsScreenState();
}

class _AffectationsScreenState extends State<AffectationsScreen> {
  final List<Affectation> _affectations = List.of(MockData.affectations);

  String? _enseignantId;
  String? _moduleId;
  String? _groupeId;
  int _reinit = 0; // change la clé des listes déroulantes pour les vider

  String _nomEnseignant(String id) {
    for (final u in MockData.enseignants) {
      if (u.id == id) return u.nomComplet;
    }
    return id;
  }

  String _nomModule(String id) {
    for (final m in MockData.modules) {
      if (m.id == id) return m.nom;
    }
    return id;
  }

  String _nomGroupe(String id) {
    for (final g in MockData.groupes) {
      if (g.id == id) return g.nom;
    }
    return id;
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte)));
  }

  void _affecter() {
    if (_enseignantId == null || _moduleId == null || _groupeId == null) {
      _message('Choisissez un enseignant, un module et un groupe.');
      return;
    }
    final existe = _affectations.any((a) =>
        a.enseignantId == _enseignantId &&
        a.moduleId == _moduleId &&
        a.groupeId == _groupeId);
    if (existe) {
      _message('Cette affectation existe déjà.');
      return;
    }
    setState(() {
      _affectations.insert(
        0,
        Affectation(
          id: 'a${DateTime.now().millisecondsSinceEpoch}',
          enseignantId: _enseignantId!,
          moduleId: _moduleId!,
          groupeId: _groupeId!,
        ),
      );
      _enseignantId = null;
      _moduleId = null;
      _groupeId = null;
      _reinit++;
    });
    _message('Affectation ajoutée');
  }

  void _supprimer(Affectation a) {
    setState(() => _affectations.removeWhere((x) => x.id == a.id));
    _message('Affectation supprimée');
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
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            // Style de la carte : AppTheme.cardTheme.
            Card(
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
                        for (final u in MockData.enseignants)
                          DropdownMenuItem(
                              value: u.id, child: Text(u.nomComplet)),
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
                        for (final m in MockData.modules)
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
                        for (final g in MockData.groupes)
                          DropdownMenuItem(value: g.id, child: Text(g.nom)),
                      ],
                      onChanged: (v) => _groupeId = v,
                    ),
                    const SizedBox(height: 16),
                    CustomButton(label: 'Affecter', onPressed: _affecter),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_affectations.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_affectations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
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
            for (final a in _affectations)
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
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.absent),
                    onPressed: () => _supprimer(a),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
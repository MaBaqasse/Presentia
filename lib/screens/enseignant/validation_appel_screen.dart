import 'package:flutter/material.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/app_bar_custom.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/status_chip.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';

class ValidationAppelScreen extends StatefulWidget {
  const ValidationAppelScreen({super.key});

  @override
  State<ValidationAppelScreen> createState() => _ValidationAppelScreenState();
}

class _ValidationAppelScreenState extends State<ValidationAppelScreen> {
  // Résultat simulé de l'analyse IA (semaine 2 : renvoyé par l'API)
  final List<LigneAppelVocal> _lignes = MockData.lignesAppelVocal;

  // Choix de l'enseignant pour chaque ligne (les lignes IA ne changent pas)
  late final List<String?> _etudiants;
  late final List<StatutAbsence?> _statuts;

  @override
  void initState() {
    super.initState();
    _etudiants = _lignes.map((l) => l.etudiantId).toList();
    _statuts = _lignes.map((l) => l.statut).toList();
  }

  int get _nbATraiter {
    var n = 0;
    for (var i = 0; i < _lignes.length; i++) {
      if (_etudiants[i] == null || _statuts[i] == null) n++;
    }
    return n;
  }

  int _compter(EtatLigne etat) => _lignes.where((l) => l.etat == etat).length;

  Widget _chip(LigneAppelVocal ligne) {
    switch (ligne.etat) {
      case EtatLigne.reconnu:
        return const StatusChip(type: StatusType.present, label: 'Reconnu');
      case EtatLigne.aVerifier:
        return const StatusChip(type: StatusType.pending, label: 'À vérifier');
      case EtatLigne.nonTraite:
        return const StatusChip(type: StatusType.neutral, label: 'Non traité');
    }
  }

  Future<void> _valider() async {
    final n = _nbATraiter;
    if (n > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$n ligne(s) à traiter avant de valider.')),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Valider l\'appel ?'),
        content: const Text(
          'Les présences et les absences seront enregistrées. '
          '(Maquette : rien n\'est sauvegardé en semaine 1.)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appel validé (simulation).')),
    );
    Navigator.popUntil(
      context,
      (route) =>
          route.settings.name == AppRoutes.feuilleAppel || route.isFirst,
    );
  }

  Widget _carte(int i) {
    final ligne = _lignes[i];
    final idEtu = _etudiants[i];
    final nom =
        idEtu == null ? null : MockData.utilisateurParId(idEtu)?.nomComplet;
    final texte = Theme.of(context).textTheme;
    final statut = _statuts[i];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    nom ?? 'Étudiant non reconnu',
                    style: texte.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                _chip(ligne),
              ],
            ),
            if (ligne.entendu != null) ...[
              const SizedBox(height: 4),
              Text('Entendu : « ${ligne.entendu} »', style: texte.bodyMedium),
            ],
            if (ligne.confiance > 0) ...[
              const SizedBox(height: 2),
              Text('Confiance : ${ligne.confiance} %',
                  style: texte.bodySmall),
            ],
            if (idEtu == null) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey('etudiant-$i'),
                decoration: const InputDecoration(
                  labelText: 'Choisir l\'étudiant',
                  prefixIcon: Icon(Icons.person_search),
                ),
                items: MockData.etudiants
                    .where((u) => u.actif)
                    .map((u) => DropdownMenuItem<String>(
                          value: u.id,
                          child: Text(u.nomComplet),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _etudiants[i] = v),
              ),
            ],
            const SizedBox(height: 10),
            SegmentedButton<StatutAbsence>(
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                    value: StatutAbsence.present, label: Text('Présent')),
                ButtonSegment(
                    value: StatutAbsence.absent, label: Text('Absent')),
              ],
              selected: (statut == StatutAbsence.present ||
                      statut == StatutAbsence.absent)
                  ? <StatutAbsence>{statut!}
                  : <StatutAbsence>{},
              onSelectionChanged: (s) =>
                  setState(() => _statuts[i] = s.isEmpty ? null : s.first),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texte = Theme.of(context).textTheme;
    final aTraiter = _nbATraiter;

    return Scaffold(
      appBar: const AppBarCustom(title: 'Validation de l\'appel'),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.fact_check,
                                  color: AppColors.primaryDark),
                              const SizedBox(width: 8),
                              Text('Résultat de l\'analyse',
                                  style: texte.titleMedium),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_compter(EtatLigne.reconnu)} reconnu(s) · '
                            '${_compter(EtatLigne.aVerifier)} à vérifier · '
                            '${_compter(EtatLigne.nonTraite)} non traité(s)',
                            style: texte.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Aucune absence n\'est enregistrée avant votre '
                            'validation.',
                            style: texte.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (var i = 0; i < _lignes.length; i++) _carte(i),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: CustomButton(
                label: aTraiter == 0
                    ? 'Valider l\'appel'
                    : 'Valider l\'appel ($aTraiter à traiter)',
                icon: Icons.check,
                onPressed: _valider,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

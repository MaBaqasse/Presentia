import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/status_chip.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/screens/enseignant/seances_screen.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/auth_service.dart';

class ReclamationsScreen extends StatefulWidget {
  const ReclamationsScreen({super.key});
  @override
  State<ReclamationsScreen> createState() => _ReclamationsScreenState();
}

class _ReclamationsScreenState extends State<ReclamationsScreen> {
  final Map<String, TextEditingController> _reponses = {};

  bool _traitees = false;

  @override
  void dispose() {
    for (final c in _reponses.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _traiter(Reclamation r, StatutReclamation statut) async {
    final action =
        statut == StatutReclamation.acceptee ? 'Accepter' : 'Refuser';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('$action la réclamation ?'),
        content: const Text('Confirmez votre décision.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      final i = MockData.reclamations.indexWhere((x) => x.id == r.id);
      MockData.reclamations[i] = r.copyWith(
          statut: statut, reponse: _reponses[r.id]!.text.trim());
      if (statut == StatutReclamation.acceptee) {
        // L'identifiant d'une réclamation est celui de son absence.
        final j = MockData.absences.indexWhere((a) => a.id == r.id);
        if (j != -1) {
          MockData.absences[j] =
              MockData.absences[j].copyWith(statut: StatutAbsence.annulee);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthService>().utilisateur;
    final liste =
        MockData.reclamationsDeEnseignant(user?.id ?? 'u-ens1');
    final attente = liste
        .where((r) => r.statut == StatutReclamation.enAttente)
        .toList();
    final traitees = liste
        .where((r) => r.statut != StatutReclamation.enAttente)
        .toList();
    final visibles = _traitees ? traitees : attente;

    return Scaffold(
      appBar: const EnseignantAppBar(
        titre: 'Réclamations reçues',
        sousTitre: 'Demandes des étudiants',
        avecCompte: true,
      ),
      body: Largeur(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.primary,
                  selectedForegroundColor: Colors.white,
                ),
                segments: [
                  ButtonSegment(
                      value: false,
                      label: Text('En attente (${attente.length})')),
                  ButtonSegment(
                      value: true,
                      label: Text('Traitées (${traitees.length})')),
                ],
                selected: {_traitees},
                onSelectionChanged: (v) => setState(() => _traitees = v.first),
              ),
            ),
          ),
          Expanded(
            child: ListView(children: [
              if (visibles.isEmpty) const EtatVide('Aucune réclamation'),
              for (final r in visibles) _carte(r),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _carte(Reclamation r) {
    final etudiant =
        MockData.utilisateurs.firstWhere((u) => u.id == r.etudiantId);
    final seance = MockData.seances.firstWhere((s) => s.id == r.seanceId);
    final Object? reponse = r.reponse;
    final champ = _reponses.putIfAbsent(r.id, TextEditingController.new);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Pastille(texte: '${etudiant.prenom[0]}${etudiant.nom[0]}'),
              const SizedBox(width: 12),
              Expanded(
                child: Text('${etudiant.nom} ${etudiant.prenom}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark)),
              ),
              switch (r.statut) {
                StatutReclamation.enAttente => const StatusChip(
                    type: StatusType.pending, label: 'En attente'),
                StatutReclamation.acceptee => const StatusChip(
                    type: StatusType.present, label: 'Acceptée'),
                StatutReclamation.refusee => const StatusChip(
                    type: StatusType.absent, label: 'Refusée'),
              },
            ]),
            Text(
                '${nomModule(seance.moduleId)} · ${formaterDate(seance.date)}'),
            const SizedBox(height: 8),
            Text('Motif : ${r.motif}'),
            if (r.statut == StatutReclamation.enAttente) ...[
              const SizedBox(height: 12),
              TextField(
                controller: champ,
                decoration: const InputDecoration(
                    labelText: 'Réponse (facultative)'),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: CustomButton(
                    label: 'Accepter',
                    color: AppColors.present,
                    onPressed: () => _traiter(r, StatutReclamation.acceptee),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    label: 'Refuser',
                    color: AppColors.absent,
                    onPressed: () => _traiter(r, StatutReclamation.refusee),
                  ),
                ),
              ]),
            ] else if (reponse != null && '$reponse'.isNotEmpty)
              Text('Réponse : $reponse'),
          ],
        ),
      ),
    );
  }
}
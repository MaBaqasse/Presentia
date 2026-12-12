import 'package:flutter/material.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/status_chip.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/screens/enseignant/seances_screen.dart';

class FeuilleAppelScreen extends StatefulWidget {
  const FeuilleAppelScreen({super.key});
  @override
  State<FeuilleAppelScreen> createState() => _FeuilleAppelScreenState();
}

class _FeuilleAppelScreenState extends State<FeuilleAppelScreen> {
  /// Changements pas encore enregistrés.
  final Map<String, StatutAbsence> _modifs = {};

  @override
  Widget build(BuildContext context) {
    final seanceId = AppRoutes.lireArgument<String>(context);
    final seance = MockData.seances.firstWhere((s) => s.id == seanceId);
    final etudiants = MockData.etudiants
        .where((e) => e.groupeId == seance.groupeId && e.actif)
        .toList();
    final enregistres = {
      for (final a in MockData.absencesDeSeance(seanceId))
        a.etudiantId: a.statut
    };
    StatutAbsence statut(String id) =>
        _modifs[id] ?? enregistres[id] ?? StatutAbsence.present;
    final nbAbsents =
        etudiants.where((e) => statut(e.id) == StatutAbsence.absent).length;

    void enregistrer() {
      for (final e in etudiants) {
        if (!_modifs.containsKey(e.id) && enregistres.containsKey(e.id)) {
          continue;
        }
        MockData.absences.removeWhere(
            (a) => a.seanceId == seanceId && a.etudiantId == e.id);
        MockData.absences.add(Absence.creer(
          seanceId: seanceId,
          etudiantId: e.id,
          statut: statut(e.id),
          methode: Methode.manuelle,
          date: DateTime.now(),
        ));
      }
      _modifs.clear();
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Feuille enregistrée')));
      Navigator.pop(context);
    }

    return Scaffold(
      appBar: EnseignantAppBar(
        titre: "Feuille d'appel",
        sousTitre: '${nomModule(seance.moduleId)} – '
            '${nomGroupe(seance.groupeId)} – ${formaterDate(seance.date)}',
      ),
      body: Largeur(
        child: Column(children: [
        Card(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${etudiants.length - nbAbsents} présents',
                      style: const TextStyle(
                          color: AppColors.present,
                          fontWeight: FontWeight.bold)),
                  Text('$nbAbsents absents',
                      style: const TextStyle(
                          color: AppColors.absent,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: etudiants.isEmpty
                    ? 0
                    : (etudiants.length - nbAbsents) / etudiants.length,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                color: AppColors.present,
                backgroundColor: etudiants.isEmpty
                    ? AppColors.background
                    : AppColors.absent,
              ),
            ]),
          ),
        ),
        Expanded(
          child: ListView(children: [
            if (etudiants.isEmpty) const EtatVide('Aucun étudiant'),
            for (final e in etudiants)
              Card(
                child: ListTile(
                  leading: Pastille(texte: '${e.prenom[0]}${e.nom[0]}'),
                  title: Text('${e.nom} ${e.prenom}', style: styleTitre),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    switch (statut(e.id)) {
                      StatutAbsence.present =>
                        const StatusChip(type: StatusType.present),
                      StatutAbsence.absent =>
                        const StatusChip(type: StatusType.absent),
                      StatutAbsence.annulee => const StatusChip(
                          type: StatusType.present, label: 'Annulée'),
                    },
                    const SizedBox(width: 8),
                    Switch(
                      value: statut(e.id) != StatutAbsence.absent,
                      activeTrackColor: AppColors.present,
                      onChanged: (present) => setState(() => _modifs[e.id] =
                          present
                              ? StatutAbsence.present
                              : StatutAbsence.absent),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: CustomButton(
                  label: 'Vocal',
                  icon: Icons.mic,
                  color: AppColors.accent,
                  onPressed: () => Navigator.pushNamed(
                      context, AppRoutes.appelVocal,
                      arguments: seanceId),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CustomButton(
                  label: 'Caméra',
                  icon: Icons.photo_camera,
                  outlined: true,
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Appel par caméra : bientôt disponible')),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            CustomButton(label: 'Enregistrer', onPressed: enregistrer),
          ]),
        ),
      ]),
      ),
    );
  }
}
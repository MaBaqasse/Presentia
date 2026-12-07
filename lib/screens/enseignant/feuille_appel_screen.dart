import 'package:flutter/material.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/enseignant/seances_screen.dart';

class FeuilleAppelScreen extends StatefulWidget {
  const FeuilleAppelScreen({super.key});

  @override
  State<FeuilleAppelScreen> createState() => _FeuilleAppelScreenState();
}

class _FeuilleAppelScreenState extends State<FeuilleAppelScreen> {
  /// Séance utilisée si on ouvre l'écran directement par l'adresse.
  static const SeanceAffichee _parDefaut = SeanceAffichee(
    id: 's1',
    module: 'Mobile',
    groupe: 'Groupe 1',
    groupeId: 'g1',
    date: '02/12/2026',
    horaire: '08h30 – 10h30',
  );

  /// Identifiants des étudiants marqués absents (données factices).
  final Set<String> _absents = {'u-etu2', 'u-etu5'};

  void _basculer(String idEtudiant) {
    setState(() {
      if (_absents.contains(idEtudiant)) {
        _absents.remove(idEtudiant);
      } else {
        _absents.add(idEtudiant);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final argument = ModalRoute.of(context)?.settings.arguments;
    final seance = argument is SeanceAffichee ? argument : _parDefaut;

    final List<Utilisateur> etudiants = MockData.etudiants
        .where((e) => e.groupeId == seance.groupeId && e.actif)
        .toList();

    final nbAbsents = etudiants.where((e) => _absents.contains(e.id)).length;
    final nbPresents = etudiants.length - nbAbsents;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Feuille d'appel"),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // En-tête : séance et compteurs
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${seance.module} – ${seance.groupe} – ${seance.date}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '$nbPresents présents',
                      style: const TextStyle(
                        color: AppColors.present,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Text('  ·  '),
                    Text(
                      '$nbAbsents absents',
                      style: const TextStyle(
                        color: AppColors.absent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Liste des étudiants
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: etudiants.length,
              itemBuilder: (context, index) {
                final etudiant = etudiants[index];
                final absent = _absents.contains(etudiant.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    title: Text(
                      '${etudiant.nom} ${etudiant.prenom}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: absent ? AppColors.absent : AppColors.present,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            absent ? 'Absent' : 'Présent',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        TextButton(
                          onPressed: () => _basculer(etudiant.id),
                          child: const Text('Modif.'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Boutons du bas
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.mic),
                      label: const Text('Appel vocal'),
                      onPressed: () => Navigator.pushNamed(
                        context,
                        AppRoutes.appelVocal,
                        arguments: seance,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Feuille enregistrée : $nbPresents présents, '
                              '$nbAbsents absents',
                            ),
                          ),
                        );
                        Navigator.pop(context);
                      },
                      child: const Text('Enregistrer la feuille'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
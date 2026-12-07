import 'package:flutter/material.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';

/// Séance affichée dans la liste (données factices de la semaine 1).
/// En semaine 2, elle sera remplacée par les séances de Firestore.
class SeanceAffichee {
  final String id;
  final String module;
  final String groupe;
  final String groupeId;
  final String date;
  final String horaire;

  const SeanceAffichee({
    required this.id,
    required this.module,
    required this.groupe,
    required this.groupeId,
    required this.date,
    required this.horaire,
  });
}

class SeancesScreen extends StatelessWidget {
  const SeancesScreen({super.key});

  static const List<SeanceAffichee> _seances = [
    SeanceAffichee(
      id: 's1',
      module: 'Mobile',
      groupe: 'Groupe 1',
      groupeId: 'g1',
      date: '02/12/2026',
      horaire: '08h30 – 10h30',
    ),
    SeanceAffichee(
      id: 's2',
      module: 'Réseaux',
      groupe: 'Groupe 1',
      groupeId: 'g1',
      date: '02/12/2026',
      horaire: '10h45 – 12h45',
    ),
    SeanceAffichee(
      id: 's3',
      module: 'Mobile',
      groupe: 'Groupe 2',
      groupeId: 'g2',
      date: '02/12/2026',
      horaire: '14h30 – 16h30',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mes séances'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Réclamations reçues',
            icon: const Icon(Icons.mark_email_unread_outlined),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.reclamations),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Date : 02/12/2026',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 12),
          for (final seance in _seances) _CarteSeance(seance: seance),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Création de séance : prévue en semaine 2'),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _CarteSeance extends StatelessWidget {
  final SeanceAffichee seance;

  const _CarteSeance({required this.seance});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${seance.module} – ${seance.groupe}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    seance.horaire,
                    style: const TextStyle(color: AppColors.neutral),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.feuilleAppel,
                arguments: seance,
              ),
              child: const Text('Ouvrir'),
            ),
          ],
        ),
      ),
    );
  }
}
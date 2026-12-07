import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';

enum StatutReclamation { enAttente, acceptee, refusee }

/// Réclamation affichée (données factices de la semaine 1).
/// En semaine 2, elle sera remplacée par les réclamations de Firestore.
class _Reclamation {
  final String etudiant;
  final String module;
  final String date;
  final String motif;
  StatutReclamation statut;
  String reponse;

  _Reclamation({
    required this.etudiant,
    required this.module,
    required this.date,
    required this.motif,
    this.statut = StatutReclamation.enAttente,
    this.reponse = '',
  });
}

class ReclamationsScreen extends StatefulWidget {
  const ReclamationsScreen({super.key});

  @override
  State<ReclamationsScreen> createState() => _ReclamationsScreenState();
}

class _ReclamationsScreenState extends State<ReclamationsScreen> {
  final List<_Reclamation> _reclamations = [
    _Reclamation(
      etudiant: 'Tazi Youssef',
      module: 'Mobile',
      date: '02/12',
      motif: "J'étais en salle",
    ),
    _Reclamation(
      etudiant: 'Chraibi Adam',
      module: 'Mobile',
      date: '02/12',
      motif: 'Rendez-vous médical (certificat à fournir)',
    ),
    _Reclamation(
      etudiant: 'Alaoui Nour',
      module: 'Réseaux',
      date: '28/11',
      motif: 'Erreur de saisie lors de l\'appel',
      statut: StatutReclamation.acceptee,
      reponse: 'Vérifié, absence annulée.',
    ),
  ];

  void _traiter(
    _Reclamation reclamation,
    StatutReclamation statut,
    String reponse,
  ) {
    setState(() {
      reclamation.statut = statut;
      reclamation.reponse = reponse;
    });
    final accepte = statut == StatutReclamation.acceptee;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accepte
              ? 'Réclamation acceptée : ${reclamation.etudiant}'
              : 'Réclamation refusée : ${reclamation.etudiant}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enAttente = _reclamations
        .where((r) => r.statut == StatutReclamation.enAttente)
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Réclamations reçues'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '$enAttente en attente',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.pending,
            ),
          ),
          const SizedBox(height: 12),
          for (final reclamation in _reclamations)
            _CarteReclamation(
              key: ValueKey(reclamation.etudiant + reclamation.date),
              reclamation: reclamation,
              onTraiter: _traiter,
            ),
        ],
      ),
    );
  }
}

class _CarteReclamation extends StatefulWidget {
  final _Reclamation reclamation;
  final void Function(_Reclamation, StatutReclamation, String) onTraiter;

  const _CarteReclamation({
    super.key,
    required this.reclamation,
    required this.onTraiter,
  });

  @override
  State<_CarteReclamation> createState() => _CarteReclamationState();
}

class _CarteReclamationState extends State<_CarteReclamation> {
  final TextEditingController _reponse = TextEditingController();

  @override
  void dispose() {
    _reponse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reclamation;
    final enAttente = r.statut == StatutReclamation.enAttente;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.etudiant,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                _Badge(statut: r.statut),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${r.module} · ${r.date}',
              style: const TextStyle(color: AppColors.neutral),
            ),
            const SizedBox(height: 10),
            Text('Motif : ${r.motif}'),
            const SizedBox(height: 12),
            if (enAttente) ...[
              TextField(
                controller: _reponse,
                decoration: const InputDecoration(
                  labelText: 'Réponse (facultative)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.present,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => widget.onTraiter(
                        r,
                        StatutReclamation.acceptee,
                        _reponse.text.trim(),
                      ),
                      child: const Text('Accepter'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.absent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => widget.onTraiter(
                        r,
                        StatutReclamation.refusee,
                        _reponse.text.trim(),
                      ),
                      child: const Text('Refuser'),
                    ),
                  ),
                ],
              ),
            ] else if (r.reponse.isNotEmpty)
              Text(
                'Réponse : ${r.reponse}',
                style: const TextStyle(
                  fontStyle: FontStyle.italic,
                  color: AppColors.neutral,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final StatutReclamation statut;

  const _Badge({required this.statut});

  @override
  Widget build(BuildContext context) {
    late final String texte;
    late final Color couleur;
    switch (statut) {
      case StatutReclamation.enAttente:
        texte = 'En attente';
        couleur = AppColors.pending;
      case StatutReclamation.acceptee:
        texte = 'Acceptée';
        couleur = AppColors.present;
      case StatutReclamation.refusee:
        texte = 'Refusée';
        couleur = AppColors.absent;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleur,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texte,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
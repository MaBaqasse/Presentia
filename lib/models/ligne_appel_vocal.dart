import 'package:presentia/models/absence.dart';

enum EtatLigne { reconnu, aVerifier, nonTraite }

class LigneAppelVocal {
  final String? etudiantId; // null si l'IA n'a pas reconnu l'étudiant
  final String? entendu; // texte transcrit, ex. « benani omar »
  final StatutAbsence? statut; // proposition de l'IA (null si non traité)
  final int confiance; // de 0 à 100
  final EtatLigne etat;

  const LigneAppelVocal({
    this.etudiantId,
    this.entendu,
    this.statut,
    this.confiance = 0,
    required this.etat,
  });

  Map<String, dynamic> toMap() {
    return {
      'etudiantId': etudiantId,
      'entendu': entendu,
      'statut': statut?.name,
      'confiance': confiance,
      'etat': etat.name,
    };
  }

  factory LigneAppelVocal.fromMap(Map<String, dynamic> map) {
    final statut = map['statut'] as String?;
    return LigneAppelVocal(
      etudiantId: map['etudiantId'] as String?,
      entendu: map['entendu'] as String?,
      statut: statut == null ? null : StatutAbsence.values.byName(statut),
      confiance: (map['confiance'] as num?)?.toInt() ?? 0,
      etat: EtatLigne.values.byName(map['etat'] as String),
    );
  }
}
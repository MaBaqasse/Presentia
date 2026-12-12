import 'package:presentia/models/absence.dart';

/// Voix : reconnu, aVerifier, nonTraite.
/// Visages : reconnu, aVerifier, nonReconnu, sansPhoto.
enum EtatLigne { reconnu, aVerifier, nonTraite, nonReconnu, sansPhoto }

class LigneAppelVocal {
  final String? etudiantId; // null si l'IA n'a pas reconnu l'étudiant
  final String? entendu; // voix : texte transcrit, ex. « benani omar »
  final StatutAbsence? statut; // proposition de l'IA (null si aucune)
  final int confiance; // de 0 à 100
  final EtatLigne etat;
  final Methode methode; // vocale ou visage
  final int? vues; // visages : nombre d'images où l'étudiant est vu
  final int? nbImages; // visages : nombre d'images analysées

  const LigneAppelVocal({
    this.etudiantId,
    this.entendu,
    this.statut,
    this.confiance = 0,
    required this.etat,
    this.methode = Methode.vocale,
    this.vues,
    this.nbImages,
  });

  Map<String, dynamic> toMap() {
    return {
      'etudiantId': etudiantId,
      'entendu': entendu,
      'statut': statut?.name,
      'confiance': confiance,
      'etat': etat.name,
      'methode': methode.name,
      'vues': vues,
      'nbImages': nbImages,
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
      methode: Methode.values.byName(map['methode'] as String? ?? 'vocale'),
      vues: (map['vues'] as num?)?.toInt(),
      nbImages: (map['nbImages'] as num?)?.toInt(),
    );
  }
}
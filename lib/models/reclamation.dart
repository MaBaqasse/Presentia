import 'package:presentia/models/convertisseur_date.dart';

enum StatutReclamation { enAttente, acceptee, refusee }

class Reclamation {
  final String id; // identifiant de l'absence concernée
  final String seanceId;
  final String etudiantId;
  final String motif;
  final String? justificatif; // texte facultatif, ex. « certificat médical du 02/12 »
  final StatutReclamation statut;
  final String? reponse; // réponse facultative de l'enseignant
  final DateTime date;

  const Reclamation({
    required this.id,
    required this.seanceId,
    required this.etudiantId,
    required this.motif,
    this.justificatif,
    this.statut = StatutReclamation.enAttente,
    this.reponse,
    required this.date,
  });

  String get absenceId => id;

  Reclamation copyWith({StatutReclamation? statut, String? reponse}) {
    return Reclamation(
      id: id,
      seanceId: seanceId,
      etudiantId: etudiantId,
      motif: motif,
      justificatif: justificatif,
      statut: statut ?? this.statut,
      reponse: reponse ?? this.reponse,
      date: date,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'seanceId': seanceId,
      'etudiantId': etudiantId,
      'motif': motif,
      'justificatif': justificatif,
      'statut': statut.name,
      'reponse': reponse,
      'date': ecrireDate(date),
    };
  }

  factory Reclamation.fromMap(String id, Map<String, dynamic> map) {
    return Reclamation(
      id: id,
      seanceId: map['seanceId'] as String,
      etudiantId: map['etudiantId'] as String,
      motif: map['motif'] as String,
      justificatif: map['justificatif'] as String?,
      statut: StatutReclamation.values.byName(map['statut'] as String),
      reponse: map['reponse'] as String?,
      date: lireDate(map['date']),
    );
  }
}
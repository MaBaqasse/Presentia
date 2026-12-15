import 'package:presentia/models/convertisseur_date.dart';

enum StatutAbsence { present, absent, annulee }

enum Methode { manuelle, vocale, visage }

class Absence {
  final String id; // idSeance_idEtudiant
  final String seanceId;
  final String etudiantId;
  final StatutAbsence statut;
  final Methode methode;
  final DateTime date;

  const Absence({
    required this.id,
    required this.seanceId,
    required this.etudiantId,
    required this.statut,
    required this.methode,
    required this.date,
  });

  /// Construit l'identifiant : une seule absence par séance et par étudiant.
  static String construireId(String seanceId, String etudiantId) =>
      '${seanceId}_$etudiantId';

  /// Crée une absence avec le bon identifiant.
  factory Absence.creer({
    required String seanceId,
    required String etudiantId,
    required StatutAbsence statut,
    required Methode methode,
    DateTime? date,
  }) {
    return Absence(
      id: construireId(seanceId, etudiantId),
      seanceId: seanceId,
      etudiantId: etudiantId,
      statut: statut,
      methode: methode,
      date: date ?? DateTime.now(),
    );
  }

  Absence copyWith({StatutAbsence? statut}) {
    return Absence(
      id: id,
      seanceId: seanceId,
      etudiantId: etudiantId,
      statut: statut ?? this.statut,
      methode: methode,
      date: date,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'seanceId': seanceId,
      'etudiantId': etudiantId,
      'statut': statut.name,
      'methode': methode.name,
      'date': ecrireDate(date),
    };
  }

  factory Absence.fromMap(String id, Map<String, dynamic> map) {
    return Absence(
      id: id,
      seanceId: map['seanceId'] as String,
      etudiantId: map['etudiantId'] as String,
      statut: StatutAbsence.values.byName(map['statut'] as String),
      methode: Methode.values.byName(map['methode'] as String),
      date: lireDate(map['date']),
    );
  }
}
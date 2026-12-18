import 'package:presentia/models/convertisseur_date.dart';

class Seance {
  final String id;
  final String moduleId;
  final String groupeId;
  final String enseignantId;
  final DateTime date;
  final String heureDebut; // format '08:30'
  final String heureFin; // format '10:30'

  const Seance({
    required this.id,
    required this.moduleId,
    required this.groupeId,
    required this.enseignantId,
    required this.date,
    required this.heureDebut,
    required this.heureFin,
  });

  /// Texte prêt à afficher : « 08h30 – 10h30 ».
  String get horaire => '${_enH(heureDebut)} – ${_enH(heureFin)}';

  static String _enH(String h) => h.replaceAll(':', 'h');

  Map<String, dynamic> toMap() {
    return {
      'moduleId': moduleId,
      'groupeId': groupeId,
      'enseignantId': enseignantId,
      'date': ecrireDate(date),
      'heureDebut': heureDebut,
      'heureFin': heureFin,
    };
  }

  factory Seance.fromMap(String id, Map<String, dynamic> map) {
    return Seance(
      id: id,
      moduleId: map['moduleId'] as String,
      groupeId: map['groupeId'] as String,
      enseignantId: map['enseignantId'] as String,
      date: lireDate(map['date']),
      heureDebut: map['heureDebut'] as String,
      heureFin: map['heureFin'] as String,
    );
  }
}
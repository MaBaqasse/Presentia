import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:presentia/models/absence.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/services/seance_service.dart';

/// Nombre d'absences autorisées par module (à changer ici seulement).
const int seuilAbsences = 4;

/// Présences d'un étudiant (ou d'un groupe) sur les appels enregistrés.
class Bilan {
  int total = 0; // lignes d'appel enregistrées
  int absences = 0; // absences non annulées

  void ajouter(Absence a) {
    total++;
    if (a.statut == StatutAbsence.absent) absences++;
  }

  /// Taux de présence entre 0 et 1.
  double get taux => total == 0 ? 1 : (total - absences) / total;
  int get pourcentage => (taux * 100).round();

  /// Plus qu'une absence possible, ou seuil atteint.
  bool get aSurveiller => absences >= seuilAbsences - 1;

  String get alerte {
    if (absences > seuilAbsences) return 'Seuil dépassé';
    if (absences == seuilAbsences) return 'Seuil atteint';
    return 'Attention au seuil';
  }

  String get resume => '$absences absence${absences > 1 ? 's' : ''} '
      'sur $seuilAbsences autorisées';
}

/// Bilan d'un étudiant par module. [moduleDe] : id de séance -> module.
Map<String, Bilan> bilansParModule(
    List<Absence> lignes, Map<String, String> moduleDe) {
  final bilans = <String, Bilan>{};
  for (final a in lignes) {
    final module = moduleDe[a.seanceId] ?? '';
    if (module.isEmpty) continue;
    bilans.putIfAbsent(module, Bilan.new).ajouter(a);
  }
  return bilans;
}

/// Une séance dont l'appel est enregistré.
class SeanceAppel {
  const SeanceAppel(this.seance, this.lignes);
  final Seance seance;
  final List<Absence> lignes;
  int get absents =>
      lignes.where((a) => a.statut == StatutAbsence.absent).length;

  /// Sert à filtrer par module et groupe.
  String get classe => '${seance.moduleId}|${seance.groupeId}';
}

/// Données du tableau de bord de l'enseignant (lecture seule).
class DonneesTableau {
  const DonneesTableau(this.appels, this.modules, this.groupes, this.noms);

  /// Appels enregistrés, du plus ancien au plus récent.
  final List<SeanceAppel> appels;
  final Map<String, String> modules;
  final Map<String, String> groupes;

  /// id de l'étudiant -> nom complet.
  final Map<String, String> noms;

  String libelleClasse(String classe) {
    final p = classe.split('|');
    return '${modules[p[0]] ?? p[0]} – ${groupes[p[1]] ?? p[1]}';
  }

  static Future<DonneesTableau> charger(String enseignantId) async {
    final db = FirebaseFirestore.instance;
    final modules = await SeanceService.noms('modules');
    final groupes = await SeanceService.noms('groupes');
    final q = await db
        .collection('seances')
        .where('enseignantId', isEqualTo: enseignantId)
        .get();
    // Une requête par séance : les règles Firestore la contrôlent ainsi.
    final tous = await Future.wait([
      for (final d in q.docs)
        () async {
          final abs = await db
              .collection('absences')
              .where('seanceId', isEqualTo: d.id)
              .get();
          return SeanceAppel(Seance.fromMap(d.id, d.data()),
              [for (final a in abs.docs) Absence.fromMap(a.id, a.data())]);
        }()
    ]);
    final appels = tous.where((a) => a.lignes.isNotEmpty).toList()
      ..sort((a, b) {
        final jour = a.seance.date.compareTo(b.seance.date);
        return jour != 0
            ? jour
            : a.seance.heureDebut.compareTo(b.seance.heureDebut);
      });
    final ids = {
      for (final s in appels)
        for (final a in s.lignes)
          if (a.statut == StatutAbsence.absent) a.etudiantId
    };
    final noms = <String, String>{};
    await Future.wait([
      for (final id in ids)
        () async {
          final u = await db.collection('utilisateurs').doc(id).get();
          if (u.exists) {
            noms[id] = Utilisateur.fromMap(u.id, u.data()!).nomComplet;
          }
        }()
    ]);
    return DonneesTableau(appels, modules, groupes, noms);
  }
}

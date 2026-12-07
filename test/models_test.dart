import 'package:flutter_test/flutter_test.dart';

import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/models/seance.dart';

void main() {
  test('Seance : toMap puis fromMap redonne la même séance', () {
    final s = MockData.seances.first;
    final copie = Seance.fromMap(s.id, s.toMap());
    expect(copie.date, s.date);
    expect(copie.horaire, '08h30 – 10h30');
  });

  test('Absence : identifiant idSeance_idEtudiant et aller-retour', () {
    expect(Absence.construireId('s1', 'u-etu2'), 's1_u-etu2');
    final a = MockData.absences.first;
    final copie = Absence.fromMap(a.id, a.toMap());
    expect(copie.statut, a.statut);
    expect(copie.date, a.date);
  });

  test('Reclamation : aller-retour toMap / fromMap', () {
    final r = MockData.reclamations.last;
    final copie = Reclamation.fromMap(r.id, r.toMap());
    expect(copie.statut, r.statut);
    expect(copie.motif, r.motif);
  });

  test('MockData : les identifiants sont cohérents', () {
    final seanceIds = MockData.seances.map((s) => s.id).toSet();
    final etudiantIds = MockData.etudiants.map((e) => e.id).toSet();
    final absenceIds = MockData.absences.map((a) => a.id).toSet();

    for (final a in MockData.absences) {
      expect(seanceIds, contains(a.seanceId));
      expect(etudiantIds, contains(a.etudiantId));
    }
    for (final r in MockData.reclamations) {
      expect(absenceIds, contains(r.id));
    }
    expect(absenceIds.length, MockData.absences.length); // pas de doublon
  });
}
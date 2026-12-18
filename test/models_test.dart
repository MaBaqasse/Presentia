import 'package:flutter_test/flutter_test.dart';

import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:presentia/models/convertisseur_date.dart';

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

    test('Utilisateur : visageEnregistre, aller-retour et valeur par défaut', () {
    final avec = MockData.etudiants.firstWhere((e) => e.id == 'u-etu1');
    final sans = MockData.etudiants.firstWhere((e) => e.id == 'u-etu5');
    expect(avec.visageEnregistre, true);
    expect(sans.visageEnregistre, false);
    expect(Utilisateur.fromMap(avec.id, avec.toMap()).visageEnregistre, true);

    // Un ancien document sans le champ doit donner "faux".
    final ancien = Utilisateur.fromMap('x', {
      'nom': 'A', 'prenom': 'B', 'email': 'a@b.ma', 'role': 'etudiant',
    });
    expect(ancien.visageEnregistre, false);
  });

  test('Lignes d\'appel par visages : cohérentes avec les étudiants', () {
    final etudiants = {for (final e in MockData.etudiants) e.id: e};
    for (final l in MockData.lignesAppelVisage) {
      expect(l.methode, Methode.visage);
      expect(etudiants, contains(l.etudiantId));

      final copie = LigneAppelVocal.fromMap(l.toMap());
      expect(copie.etat, l.etat);
      expect(copie.vues, l.vues);
      expect(copie.methode, Methode.visage);

      if (l.etat == EtatLigne.sansPhoto) {
        expect(l.statut, isNull); // aucune proposition
        expect(etudiants[l.etudiantId]!.visageEnregistre, false);
      }
    }
  });

    test('Dates : écrites en Timestamp, relues sans perte', () {
    final s = MockData.seances.first;
    expect(s.toMap()['date'], isA<Timestamp>());
    expect(MockData.absences.first.toMap()['date'], isA<Timestamp>());
    expect(MockData.reclamations.first.toMap()['date'], isA<Timestamp>());
    expect(Seance.fromMap(s.id, s.toMap()).date, s.date);
  });

  test('Dates : l\'ancien texte ISO est encore accepté', () {
    final attendu = DateTime(2026, 12, 2, 10, 35);
    expect(lireDate(attendu.toIso8601String()), attendu);
    expect(lireDate(Timestamp.fromDate(attendu)), attendu);

    final s = MockData.seances.first;
    final ancien = Map<String, dynamic>.from(s.toMap())
      ..['date'] = s.date.toIso8601String();
    expect(Seance.fromMap(s.id, ancien).date, s.date);
  });
}
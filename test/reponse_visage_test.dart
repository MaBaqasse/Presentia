import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:presentia/models/absence.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';

const reponseApi = '''
{
  "lignes": [
    {"etudiantId": "a", "entendu": null, "statut": "present", "confiance": 96,
     "etat": "reconnu", "methode": "visage", "vues": 4, "nbImages": 4},
    {"etudiantId": "b", "entendu": null, "statut": "absent", "confiance": 0,
     "etat": "nonReconnu", "methode": "visage", "vues": 0, "nbImages": 4},
    {"etudiantId": "c", "entendu": null, "statut": "present", "confiance": 71,
     "etat": "aVerifier", "methode": "visage", "vues": 1, "nbImages": 4},
    {"etudiantId": "d", "entendu": null, "statut": null, "confiance": 0,
     "etat": "sansPhoto", "methode": "visage", "vues": null, "nbImages": 4}
  ],
  "visagesNonIdentifies": 2,
  "nbImages": 4
}
''';

void main() {
  test('La réponse de /appel-visage est lue par LigneAppelVocal.fromMap', () {
    final json = jsonDecode(reponseApi) as Map<String, dynamic>;
    final lignes = (json['lignes'] as List)
        .map((l) => LigneAppelVocal.fromMap(l as Map<String, dynamic>))
        .toList();

    expect(lignes.length, 4);
    expect(json['visagesNonIdentifies'], 2);
    expect(lignes[0].etat, EtatLigne.reconnu);
    expect(lignes[0].statut, StatutAbsence.present);
    expect(lignes[0].methode, Methode.visage);
    expect(lignes[1].etat, EtatLigne.nonReconnu);
    expect(lignes[3].etat, EtatLigne.sansPhoto);
    expect(lignes[3].statut, isNull);
    expect(lignes[3].vues, isNull);
  });

  test('Les clés de l\'API sont exactement celles de toMap', () {
    final json = jsonDecode(reponseApi) as Map<String, dynamic>;
    final premiere = (json['lignes'] as List).first as Map<String, dynamic>;
    final clesFlutter = LigneAppelVocal.fromMap(premiere).toMap().keys.toSet();
    expect(premiere.keys.toSet(), clesFlutter);
  });
}
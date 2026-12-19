import 'dart:convert';

import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/config/app_config.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/services/seance_service.dart';

/// Délai d'attente de l'analyse : 2 x le temps mesuré, au moins 60 s.
/// Mesure actuelle : moins d'une seconde pour 12 visages (vidéo de test).
/// À ajuster avec une vraie vidéo de 15 s sur l'ordinateur de la démonstration.
const Duration delaiAnalyse = Duration(seconds: 60);

class ResultatAppelVisage {
  final List<LigneAppelVocal> lignes;
  final int visagesNonIdentifies;
  final int nbImages;

  /// Vrai si c'est la réponse enregistrée (mode démonstration), pas une vraie analyse.
  final bool simule;

  const ResultatAppelVisage({
    required this.lignes,
    required this.visagesNonIdentifies,
    required this.nbImages,
    this.simule = false,
  });
}

/// Groupe de la séance (Firestore) : la liste envoyée au serveur.
Future<List<Utilisateur>> _groupeDeLaSeance(String seanceId) async {
  final seance = await SeanceService.seance(seanceId);
  if (seance == null) return [];
  return SeanceService.etudiantsDuGroupe(seance.groupeId);
}

Future<ResultatAppelVisage> analyserVideo({
  required String seanceId,
  required String cheminVideo,
}) async {
  final etudiants = await _groupeDeLaSeance(seanceId);
  try {
    final groupe = etudiants
        .map((e) => {'id': e.id, 'prenom': e.prenom, 'nom': e.nom})
        .toList();

    final json = await ApiClient.instance.post(
      '/appel-visage',
      champs: {'groupe': jsonEncode(groupe)},
      fichiers: [FichierEnvoi.chemin('video', cheminVideo, 'classe.mp4')],
      delai: delaiAnalyse,
    );
    return ResultatAppelVisage(
      lignes: (json['lignes'] as List)
          .map((l) => LigneAppelVocal.fromMap(l as Map<String, dynamic>))
          .toList(),
      visagesNonIdentifies: json['visagesNonIdentifies'] as int,
      nbImages: json['nbImages'] as int,
    );
  } on ApiException catch (e) {
    // statut == null : serveur injoignable (réseau, délai), pas une erreur de l'API
    if (AppConfig.modeHorsLigne && e.statut == null) {
      return ResultatAppelVisage(
        lignes: etudiants.isEmpty
            ? MockData.lignesAppelVisage
            : _lignesSimulees(etudiants),
        visagesNonIdentifies: 2,
        nbImages: 4,
        simule: true,
      );
    }
    rethrow;
  }
}

/// Réponse de démonstration sur le vrai groupe de la séance (tests dans
/// Chrome, ou mode hors ligne).
Future<ResultatAppelVisage> reponseSimulee(String seanceId) async {
  final etudiants = await _groupeDeLaSeance(seanceId);
  return ResultatAppelVisage(
    lignes: etudiants.isEmpty
        ? MockData.lignesAppelVisage
        : _lignesSimulees(etudiants),
    visagesNonIdentifies: 2,
    nbImages: 4,
    simule: true,
  );
}

/// Réponse de démonstration construite sur le vrai groupe (mode hors ligne).
List<LigneAppelVocal> _lignesSimulees(List<Utilisateur> etudiants) {
  const etats = [
    'reconnu', 'reconnu', 'aVerifier', 'reconnu', 'nonReconnu', 'reconnu',
    'sansPhoto',
  ];
  return [
    for (var i = 0; i < etudiants.length; i++)
      _ligneSimulee(etudiants[i].id, etats[i % etats.length]),
  ];
}

LigneAppelVocal _ligneSimulee(String id, String etat) =>
    LigneAppelVocal.fromMap({
      'etudiantId': id,
      'entendu': null,
      'statut': etat == 'sansPhoto'
          ? null
          : (etat == 'nonReconnu' ? 'absent' : 'present'),
      'confiance': etat == 'reconnu' ? 94 : (etat == 'aVerifier' ? 71 : 0),
      'etat': etat,
      'methode': 'visage',
      'vues': etat == 'sansPhoto'
          ? null
          : (etat == 'nonReconnu' ? 0 : (etat == 'aVerifier' ? 1 : 4)),
      'nbImages': 4,
    });
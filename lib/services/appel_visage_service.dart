import 'dart:convert';

import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/config/app_config.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';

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

Future<ResultatAppelVisage> analyserVideo({
  required String seanceId,
  required String cheminVideo,
}) async {
  try {
    // Le groupe (liste des étudiants) vient de la séance : à brancher par P4.
    final groupe = MockData.etudiants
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
        lignes: MockData.lignesAppelVisage,
        visagesNonIdentifies: MockData.visagesNonIdentifies,
        nbImages: 4,
        simule: true,
      );
    }
    rethrow;
  }
}
import 'dart:convert';

import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/config/app_config.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/services/appel_visage_service.dart';
import 'package:presentia/services/seance_service.dart';

/// Délai d'attente de l'analyse : le premier appel charge le modèle Whisper
/// sur le serveur, ce qui prend plus longtemps que les suivants.
const Duration delaiAnalyseVocale = Duration(seconds: 120);

class ResultatAppelVocal {
  final List<LigneAppelVocal> lignes;

  /// Vrai si c'est une réponse de démonstration (serveur injoignable en mode
  /// hors ligne, ou micro indisponible), pas une vraie transcription.
  final bool simule;

  const ResultatAppelVocal({required this.lignes, this.simule = false});
}

/// Envoie l'enregistrement (WAV) et la liste du groupe au serveur
/// (`POST /appel-vocal`) et lit les propositions. Le serveur ne garde pas
/// l'audio ; l'enseignant valide avant tout enregistrement.
Future<ResultatAppelVocal> analyserAudio({
  required String seanceId,
  required String cheminAudio,
}) async {
  final seance = await SeanceService.seance(seanceId);
  final List<Utilisateur> etudiants = seance == null
      ? <Utilisateur>[]
      : await SeanceService.etudiantsDuGroupe(seance.groupeId);
  try {
    final groupe = etudiants
        .map((e) => {'id': e.id, 'prenom': e.prenom, 'nom': e.nom})
        .toList();

    final json = await ApiClient.instance.post(
      '/appel-vocal',
      champs: {'groupe': jsonEncode(groupe)},
      fichiers: [FichierEnvoi.chemin('audio', cheminAudio, 'appel.wav')],
      delai: delaiAnalyseVocale,
    );
    return ResultatAppelVocal(
      lignes: (json['lignes'] as List)
          .map((l) => LigneAppelVocal.fromMap(l as Map<String, dynamic>))
          .toList(),
    );
  } on ApiException catch (e) {
    // statut == null : serveur injoignable (réseau, délai), pas une erreur de l'API
    if (AppConfig.modeHorsLigne && e.statut == null) {
      final r = await reponseSimulee(seanceId);
      return ResultatAppelVocal(lignes: r.lignes, simule: true);
    }
    rethrow;
  }
}

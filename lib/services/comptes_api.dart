import 'dart:typed_data';

import 'package:presentia/core/api/api_client.dart';

class ComptesException implements Exception {
  final String message;
  const ComptesException(this.message);
  @override
  String toString() => message;
}

class ResultatCreation {
  final String id;
  final String motDePasse;
  final bool visageEnregistre;
  const ResultatCreation(this.id, this.motDePasse, this.visageEnregistre);
}

/// Appels de l'API comptes. Le jeton, le renouvellement après un 401, le délai
/// et la lecture de `detail` (409, 422...) sont gérés par [ApiClient].
class ComptesApi {
  /// Remplaçable dans les tests (client avec un faux jeton ou un faux serveur).
  static ApiClient client = ApiClient.instance;

  /// La photo passe par le calcul d'empreinte et la comparaison avec les
  /// autres comptes : on laisse plus de temps que les 30 secondes par défaut.
  static const _delaiPhoto = Duration(seconds: 60);

  /// Traduit l'erreur du client commun en erreur propre aux écrans admin,
  /// qui l'affichent telle quelle (« Cette photo correspond déjà à un autre
  /// compte. », « Le visage est trop petit... »).
  static Future<T> _appel<T>(Future<T> Function() appel) async {
    try {
      return await appel();
    } on ApiException catch (e) {
      throw ComptesException(e.message);
    }
  }

  /// Renvoie null si la photo est valide, sinon le message d'erreur.
  static Future<String?> verifierPhoto(Uint8List octets) async {
    try {
      await client.post(
        '/comptes/verifier-photo',
        fichiers: [FichierEnvoi.octets('photo', octets, 'photo.jpg')],
        delai: _delaiPhoto,
      );
      return null;
    } on ApiException catch (e) {
      // Pas de statut : le serveur n'a pas répondu (réseau, délai).
      return e.statut == null
          ? '${e.message} : impossible de vérifier la photo'
          : e.message;
    }
  }

  static Future<ResultatCreation> creer({
    required String prenom,
    required String nom,
    required String email,
    required String role,
    String? groupeId,
    Uint8List? photo,
  }) {
    return _appel(() async {
      final j = await client.post(
        '/comptes/creer',
        champs: {
          'prenom': prenom,
          'nom': nom,
          'email': email,
          'role': role,
          'groupe_id': ?groupeId,
        },
        fichiers: [
          if (photo != null) FichierEnvoi.octets('photo', photo, 'photo.jpg'),
        ],
        delai: _delaiPhoto,
      );
      return ResultatCreation(
        j['id'] as String,
        j['motDePasse'] as String,
        j['visageEnregistre'] as bool? ?? false,
      );
    });
  }

  static Future<void> modifier({
    required String uid,
    required String prenom,
    required String nom,
    String? groupeId,
    Uint8List? photo,
  }) {
    return _appel(() async {
      await client.post(
        '/comptes/$uid/modifier',
        champs: {
          'prenom': prenom,
          'nom': nom,
          'groupe_id': ?groupeId,
        },
        fichiers: [
          if (photo != null) FichierEnvoi.octets('photo', photo, 'photo.jpg'),
        ],
        delai: _delaiPhoto,
      );
    });
  }

  static Future<void> _action(String uid, String action) {
    return _appel(() async {
      await client.post('/comptes/$uid/$action');
    });
  }

  static Future<void> desactiver(String uid) => _action(uid, 'desactiver');
  static Future<void> reactiver(String uid) => _action(uid, 'reactiver');

  /// Renvoie le nouveau mot de passe, à montrer une seule fois.
  static Future<String> reinitialiser(String uid) {
    return _appel(() async {
      final j = await client.post('/comptes/$uid/reinitialiser');
      return j['motDePasse'] as String;
    });
  }
}
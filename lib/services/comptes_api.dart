import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:presentia/core/config/app_config.dart';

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

class ComptesApi {
  static String get _base => AppConfig.apiBaseUrl;

  /// Optionnel : permet de remplacer la source du jeton (tests).
  /// Par défaut, on utilise le jeton de l'utilisateur Firebase connecté.
  /// Sans jeton, le serveur n'accepte que le mode test (PRESENTIA_SANS_AUTH=1).
  static Future<String?> Function()? fournisseurJeton;

  static Future<String?> _jeton() async {
    final fournisseur = fournisseurJeton;
    if (fournisseur != null) return fournisseur();
    try {
      return await FirebaseAuth.instance.currentUser?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, String>> _entetes() async {
    final jeton = await _jeton();
    return {if (jeton != null) 'Authorization': 'Bearer $jeton'};
  }

  /// Lit `detail` : texte (erreur métier) ou liste (validation FastAPI).
  /// On décode en UTF-8 nous-mêmes : sans charset, http lirait du latin1
  /// et casserait les accents.
  static String _message(http.Response rep) {
    try {
      final corps = jsonDecode(utf8.decode(rep.bodyBytes));
      final detail = corps is Map ? corps['detail'] : null;
      if (detail is String) return detail;
      if (detail is List) return 'Données invalides : vérifiez le formulaire';
    } catch (_) {}
    if (rep.statusCode == 401 || rep.statusCode == 403) {
      return 'Accès refusé : reconnectez-vous en administrateur';
    }
    return 'Erreur du serveur (${rep.statusCode})';
  }

  static Future<http.Response> _appeler(
      Future<http.Response> Function() appel) async {
    try {
      return await appel().timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const ComptesException(
          'Serveur injoignable : vérifiez qu\'il est lancé');
    }
  }

  static Future<Map<String, dynamic>> _json(http.Response rep) async {
    if (rep.statusCode != 200) throw ComptesException(_message(rep));
    return jsonDecode(utf8.decode(rep.bodyBytes)) as Map<String, dynamic>;
  }

  /// Renvoie null si la photo est valide, sinon le message d'erreur.
  static Future<String?> verifierPhoto(Uint8List octets) async {
    try {
      final entetes = await _entetes();
      final rep = await _appeler(() async {
        final req = http.MultipartRequest(
            'POST', Uri.parse('$_base/comptes/verifier-photo'))
          ..headers.addAll(entetes)
          ..files.add(http.MultipartFile.fromBytes('photo', octets,
              filename: 'photo.jpg'));
        return http.Response.fromStream(await req.send());
      });
      return rep.statusCode == 200 ? null : _message(rep);
    } on ComptesException catch (e) {
      return '${e.message} : impossible de vérifier la photo';
    }
  }

  static Future<ResultatCreation> creer({
    required String prenom,
    required String nom,
    required String email,
    required String role,
    String? groupeId,
    Uint8List? photo,
  }) async {
    final entetes = await _entetes();
    final rep = await _appeler(() async {
      final req = http.MultipartRequest('POST', Uri.parse('$_base/comptes/creer'))
        ..headers.addAll(entetes)
        ..fields.addAll({
          'prenom': prenom,
          'nom': nom,
          'email': email,
          'role': role,
          'groupe_id': ?groupeId,
        });
      if (photo != null) {
        req.files.add(http.MultipartFile.fromBytes('photo', photo,
            filename: 'photo.jpg'));
      }
      return http.Response.fromStream(await req.send());
    });
    final j = await _json(rep);
    return ResultatCreation(
        j['id'] as String,
        j['motDePasse'] as String,
        j['visageEnregistre'] as bool? ?? false);
  }

  static Future<void> modifier({
    required String uid,
    required String prenom,
    required String nom,
    String? groupeId,
    Uint8List? photo,
  }) async {
    final entetes = await _entetes();
    final rep = await _appeler(() async {
      final req = http.MultipartRequest(
          'POST', Uri.parse('$_base/comptes/$uid/modifier'))
        ..headers.addAll(entetes)
        ..fields.addAll({
          'prenom': prenom,
          'nom': nom,
          'groupe_id': ?groupeId,
        });
      if (photo != null) {
        req.files.add(http.MultipartFile.fromBytes('photo', photo,
            filename: 'photo.jpg'));
      }
      return http.Response.fromStream(await req.send());
    });
    await _json(rep);
  }

  static Future<void> _action(String uid, String action) async {
    final entetes = await _entetes();
    final rep = await _appeler(() =>
        http.post(Uri.parse('$_base/comptes/$uid/$action'), headers: entetes));
    await _json(rep);
  }

  static Future<void> desactiver(String uid) => _action(uid, 'desactiver');
  static Future<void> reactiver(String uid) => _action(uid, 'reactiver');

  /// Renvoie le nouveau mot de passe, à montrer une seule fois.
  static Future<String> reinitialiser(String uid) async {
    final entetes = await _entetes();
    final rep = await _appeler(() => http.post(
        Uri.parse('$_base/comptes/$uid/reinitialiser'),
        headers: entetes));
    final j = await _json(rep);
    return j['motDePasse'] as String;
  }
}
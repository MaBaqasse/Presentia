import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'package:presentia/core/config/app_config.dart';

/// Erreur d'appel au serveur, avec un message prêt à afficher.
class ApiException implements Exception {
  final String message;
  final int? statut;
  const ApiException(this.message, {this.statut});

  @override
  String toString() => message;
}

/// Fichier à envoyer : soit des octets (photo), soit un chemin (vidéo).
class FichierEnvoi {
  const FichierEnvoi.octets(this.champ, Uint8List this.octets, [this.nom])
      : chemin = null;
  const FichierEnvoi.chemin(this.champ, String this.chemin, [this.nom])
      : octets = null;

  final String champ;
  final Uint8List? octets;
  final String? chemin;
  final String? nom;

  Future<http.MultipartFile> construire() async {
    if (octets != null) {
      return http.MultipartFile.fromBytes(champ, octets!,
          filename: nom ?? 'fichier');
    }
    return http.MultipartFile.fromPath(champ, chemin!, filename: nom);
  }
}

typedef FournisseurJeton = Future<String?> Function({bool forcer});

/// Client commun du serveur : ajoute « Authorization: Bearer <jeton> »,
/// redemande un jeton frais après un 401, et traduit les erreurs en français.
///
/// Exemple :
///   final json = await ApiClient.instance.post('/appel-visage',
///       champs: {'groupe': jsonEncode(groupe)},
///       fichiers: [FichierEnvoi.chemin('video', chemin, 'classe.mp4')],
///       delai: const Duration(seconds: 90));
class ApiClient {
  ApiClient({
    http.Client? client,
    FournisseurJeton? jeton,
    String Function()? baseUrl,
  })  : _client = client ?? http.Client(),
        _jeton = jeton ?? _jetonFirebase,
        _baseUrl = baseUrl ?? (() => AppConfig.apiBaseUrl);

  static final ApiClient instance = ApiClient();

  final http.Client _client;
  final FournisseurJeton _jeton;
  final String Function() _baseUrl;

  static Future<String?> _jetonFirebase({bool forcer = false}) async {
    try {
      return await FirebaseAuth.instance.currentUser?.getIdToken(forcer);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> get(String chemin,
      {Duration delai = const Duration(seconds: 20)}) {
    return _envoyer('GET', chemin, null, null, delai);
  }

  Future<Map<String, dynamic>> post(
    String chemin, {
    Map<String, String>? champs,
    List<FichierEnvoi>? fichiers,
    Duration delai = const Duration(seconds: 30),
  }) {
    return _envoyer('POST', chemin, champs, fichiers, delai);
  }

  Future<Map<String, dynamic>> _envoyer(
    String methode,
    String chemin,
    Map<String, String>? champs,
    List<FichierEnvoi>? fichiers,
    Duration delai,
  ) async {
    try {
      var rep = await _tenter(methode, chemin, champs, fichiers, delai, false);
      if (rep.statusCode == 401) {
        // Jeton peut-être expiré : on en demande un nouveau, une seule fois.
        rep = await _tenter(methode, chemin, champs, fichiers, delai, true);
      }
      return _lire(rep);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre.');
    } on SocketException {
      throw const ApiException(
          'Serveur injoignable. Vérifiez le Wi-Fi et l’adresse du serveur.');
    } on http.ClientException {
      throw const ApiException(
          'Serveur injoignable. Vérifiez le Wi-Fi et l’adresse du serveur.');
    }
  }

  Future<http.Response> _tenter(
    String methode,
    String chemin,
    Map<String, String>? champs,
    List<FichierEnvoi>? fichiers,
    Duration delai,
    bool forcer,
  ) async {
    final jeton = await _jeton(forcer: forcer);
    final uri = Uri.parse('${_baseUrl()}$chemin');

    final http.BaseRequest req;
    if (methode == 'GET') {
      req = http.Request('GET', uri);
    } else {
      final m = http.MultipartRequest(methode, uri);
      m.fields.addAll(champs ?? const {});
      for (final f in fichiers ?? const <FichierEnvoi>[]) {
        m.files.add(await f.construire());
      }
      req = m;
    }
    if (jeton != null) req.headers['Authorization'] = 'Bearer $jeton';

    final flux = await _client.send(req).timeout(delai);
    return http.Response.fromStream(flux).timeout(delai);
  }

  Map<String, dynamic> _lire(http.Response rep) {
    dynamic corps;
    try {
      corps = jsonDecode(utf8.decode(rep.bodyBytes));
    } catch (_) {}

    if (rep.statusCode >= 200 && rep.statusCode < 300) {
      if (corps is Map<String, dynamic>) return corps;
      throw const ApiException('Réponse du serveur illisible.');
    }
    throw ApiException(_message(rep.statusCode, corps), statut: rep.statusCode);
  }

  /// « detail » (comptes.py), « message » (/appel-visage), sinon un texte par code.
  static String _message(int statut, dynamic corps) {
    if (corps is Map) {
      final detail = corps['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      final message = corps['message'];
      if (message is String && message.isNotEmpty) return message;
      if (detail is List) return 'Données invalides : vérifiez le formulaire.';
    }
    switch (statut) {
      case 401:
        return 'Session expirée : reconnectez-vous.';
      case 403:
        return 'Accès refusé pour votre rôle.';
      case 404:
        return 'Ressource introuvable sur le serveur.';
    }
    return 'Erreur du serveur ($statut).';
  }
}
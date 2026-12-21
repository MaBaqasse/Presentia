import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Réglages communs, modifiables dans l'application (appui long sur le logo
/// de la connexion) et enregistrés sur le téléphone.
///
/// Adresse du serveur, par défaut :
/// - émulateur Android : http://10.0.2.2:8000 (l'ordinateur hôte)
/// - téléphone : http://ADRESSE_DE_L_ORDINATEUR:8000 (même réseau Wi-Fi)
/// Ordre de priorité : adresse enregistrée > --dart-define=API_URL > valeur par défaut.
class AppConfig {
  AppConfig._();

  static const String adresseParDefaut = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const _cleAdresse = 'api_url';
  static const _cleHorsLigne = 'mode_hors_ligne';

  static String _adresse = adresseParDefaut;
  static final ValueNotifier<bool> _horsLigne = ValueNotifier<bool>(false);

  /// Adresse actuelle du serveur (sans « / » final).
  static String get apiBaseUrl => _adresse;

  /// Si vrai et que le serveur est injoignable, les services (P4) renvoient
  /// la réponse enregistrée (MockData.lignesAppelVisage). Plan de secours de la démo.
  static bool get modeHorsLigne => _horsLigne.value;
  static ValueListenable<bool> get horsLigneNotifier => _horsLigne;

  /// À appeler une fois au démarrage (main.dart).
  static Future<void> charger() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _adresse = prefs.getString(_cleAdresse) ?? adresseParDefaut;
      _horsLigne.value = prefs.getBool(_cleHorsLigne) ?? false;
    } catch (_) {
      // Stockage indisponible : on garde les valeurs par défaut.
    }
  }

  /// Nettoie une saisie : ajoute http://, retire le « / » final.
  /// Renvoie null si l'adresse est inutilisable.
  static String? normaliser(String saisie) {
    var texte = saisie.trim();
    if (texte.isEmpty) return null;
    if (!texte.startsWith('http://') && !texte.startsWith('https://')) {
      texte = 'http://$texte';
    }
    while (texte.endsWith('/')) {
      texte = texte.substring(0, texte.length - 1);
    }
    final uri = Uri.tryParse(texte);
    if (uri == null || uri.host.isEmpty) return null;
    return texte;
  }

  /// Enregistre une nouvelle adresse. Renvoie false si elle est invalide.
  static Future<bool> definirAdresse(String saisie) async {
    final propre = normaliser(saisie);
    if (propre == null) return false;
    _adresse = propre;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cleAdresse, propre);
    } catch (_) {}
    return true;
  }

  static Future<void> reinitialiserAdresse() async {
    _adresse = adresseParDefaut;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cleAdresse);
    } catch (_) {}
  }

  static Future<void> definirModeHorsLigne(bool actif) async {
    _horsLigne.value = actif;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_cleHorsLigne, actif);
    } catch (_) {}
  }
}
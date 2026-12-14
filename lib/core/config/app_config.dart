/// Réglages communs. L'adresse du serveur change selon l'appareil :
/// - émulateur Android : http://10.0.2.2:8000 (l'ordinateur hôte)
/// - téléphone : http://ADRESSE_DE_L_ORDINATEUR:8000 (même réseau Wi-Fi)
class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
}
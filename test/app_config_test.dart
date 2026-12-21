import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:presentia/core/config/app_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normaliser nettoie la saisie', () {
    expect(AppConfig.normaliser('192.168.1.20:8000'), 'http://192.168.1.20:8000');
    expect(AppConfig.normaliser(' http://pc:8000/ '), 'http://pc:8000');
    expect(AppConfig.normaliser(''), isNull);
    expect(AppConfig.normaliser('http://'), isNull);
  });

  test('adresse et mode hors ligne sont enregistrés', () async {
    SharedPreferences.setMockInitialValues({});
    await AppConfig.charger();
    expect(AppConfig.apiBaseUrl, AppConfig.adresseParDefaut);
    expect(AppConfig.modeHorsLigne, false);

    expect(await AppConfig.definirAdresse('10.0.0.5:8000'), true);
    await AppConfig.definirModeHorsLigne(true);
    await AppConfig.charger(); // relit ce qui est enregistré
    expect(AppConfig.apiBaseUrl, 'http://10.0.0.5:8000');
    expect(AppConfig.modeHorsLigne, true);

    await AppConfig.reinitialiserAdresse();
    expect(AppConfig.apiBaseUrl, AppConfig.adresseParDefaut);
    await AppConfig.definirModeHorsLigne(false);
  });

  test('adresse invalide refusée', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await AppConfig.definirAdresse('   '), false);
  });
}
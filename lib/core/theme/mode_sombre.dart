import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mode sombre : le choix est gardé sur le téléphone.
class ModeSombre {
  ModeSombre._();

  static const _cle = 'mode_sombre';
  static final actif = ValueNotifier<bool>(false);

  static Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    actif.value = prefs.getBool(_cle) ?? false;
  }

  static Future<void> basculer() async {
    actif.value = !actif.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_cle, actif.value);
  }
}

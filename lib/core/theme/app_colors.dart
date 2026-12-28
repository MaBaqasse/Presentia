// lib/core/theme/app_colors.dart
import 'package:flutter/material.dart';

import 'package:presentia/core/theme/mode_sombre.dart';

class AppColors {
  static bool get _sombre => ModeSombre.actif.value;

  // barres, boutons
  static Color get primary =>
      _sombre ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9);
  // titres
  static Color get primaryDark =>
      _sombre ? const Color(0xFFF1ECFF) : const Color(0xFF2E1065);
  static const accent = Color(0xFF7C3AED); // appel vocal
  static Color get present => primary; // statut présent
  static Color get absent => // statut absent, erreurs
      _sombre ? const Color(0xFFD8B4FE) : const Color(0xFF7E22CE);
  static Color get pending => // en attente, à vérifier
      _sombre ? const Color(0xFFC084FC) : const Color(0xFF9333EA);
  static Color get neutral => // non traité
      _sombre ? const Color(0xFFADA0CF) : const Color(0xFF7A68A6);
  static Color get background =>
      _sombre ? const Color(0xFF120D22) : const Color(0xFFFBFAFF);
}

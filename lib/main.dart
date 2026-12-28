import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/app.dart';
import 'package:presentia/firebase_options.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/firebase_auth_service.dart';
import 'package:presentia/services/notification_service.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'dart:ui' show PlatformDispatcher;
import 'package:presentia/core/config/app_config.dart';
import 'package:presentia/core/theme/mode_sombre.dart';

/// Interrupteur : flutter run --dart-define=AUTH_SIMULEE=true
/// utilise la connexion simulée (comptes de MockData), sans Firebase Auth.
/// Ignoré hors du mode debug : une application installée utilise toujours Firebase.
const bool authSimulee = bool.fromEnvironment('AUTH_SIMULEE');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
    // Une erreur imprévue est journalisée mais ne ferme jamais l'application.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (erreur, pile) {
    debugPrint('Erreur non gérée : $erreur\n$pile');
    return true; // erreur « traitée » : l'application continue
  };
  ErrorWidget.builder = (details) => const Material(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Cet écran a rencontré un problème. Revenez en arrière et réessayez.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AppConfig.charger();
  await ModeSombre.charger();
  NotificationService.demarrer(); // réception des notifications (P5)

    final AuthService auth =
      (authSimulee && kDebugMode) ? AuthService() : FirebaseAuthService();
  await auth.restaurerSession(); // rouvre la session si quelqu'un est connecté
  await auth.verifierSession();

  runApp(
    ChangeNotifierProvider<AuthService>.value(
      value: auth,
      child: const PresentiaApp(),
    ),
  );
}
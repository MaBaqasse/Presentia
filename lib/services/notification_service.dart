import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Réception des notifications (FCM) : enregistre le jeton du téléphone dans
/// utilisateurs/{uid}.tokenFcm. L'envoi est fait par le serveur.
///
/// Application fermée ou en arrière-plan : Android affiche la notification.
/// Application ouverte : la bannière de « Mes absences » suffit.
class NotificationService {
  static String? _uid;

  /// À appeler une fois au lancement, après Firebase.initializeApp.
  static void demarrer() {
    FirebaseAuth.instance.authStateChanges().listen((utilisateur) async {
      final ancien = _uid;
      _uid = utilisateur?.uid;
      try {
        if (utilisateur != null) {
          await FirebaseMessaging.instance.requestPermission();
          await _enregistrer(await FirebaseMessaging.instance.getToken());
        } else if (ancien != null) {
          // Déconnexion : ce téléphone ne doit plus recevoir les
          // notifications de l'ancien compte.
          await FirebaseMessaging.instance.deleteToken();
        }
      } catch (e) {
        debugPrint('Notifications indisponibles : $e');
      }
    });

    FirebaseMessaging.instance.onTokenRefresh.listen(
      (jeton) => _enregistrer(jeton),
      onError: (Object e) => debugPrint('Jeton non renouvelé : $e'),
    );
  }

  static Future<void> _enregistrer(String? jeton) async {
    final uid = _uid;
    if (uid == null || jeton == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('utilisateurs')
          .doc(uid)
          .update({'tokenFcm': jeton});
    } catch (e) {
      debugPrint('Jeton non enregistré : $e');
    }
  }
}

import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/services/auth_service.dart';

/// Traduit n'importe quelle erreur en message français prêt à afficher.
/// Ne renvoie jamais le texte brut d'une exception inconnue.
String messageErreur(Object erreur) {
  if (erreur is AuthException) return erreur.message;
  if (erreur is ApiException) return erreur.message;

  if (erreur is TimeoutException) {
    return 'Le serveur met trop de temps à répondre. Réessayez.';
  }
  if (erreur is SocketException) {
    return 'Pas de connexion au réseau. Vérifiez votre Internet.';
  }

  if (erreur is FirebaseAuthException) {
    switch (erreur.code) {
      case 'user-disabled':
        return 'Ce compte est désactivé. Contactez l’administrateur.';
      case 'network-request-failed':
        return 'Pas de connexion au réseau. Vérifiez votre Internet.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez dans quelques minutes.';
      default: // invalid-credential, wrong-password, user-not-found...
        return 'E-mail ou mot de passe incorrect.';
    }
  }

  if (erreur is FirebaseException) {
    switch (erreur.code) {
      case 'permission-denied':
        return 'Accès refusé : vous n’avez pas le droit d’effectuer cette action.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Pas de connexion au réseau. Vérifiez votre Internet.';
      case 'deadline-exceeded':
        return 'Le serveur met trop de temps à répondre. Réessayez.';
      case 'not-found':
        return 'Donnée introuvable.';
      case 'failed-precondition':
        return 'Cette recherche n’est pas encore prête (index manquant). Prévenez l’équipe.';
      case 'unauthenticated':
        return 'Session expirée : reconnectez-vous.';
    }
    return 'Erreur de la base de données. Réessayez.';
  }

  return 'Une erreur est survenue. Réessayez.';
}
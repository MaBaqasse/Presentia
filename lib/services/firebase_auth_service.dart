import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/services/auth_service.dart';

/// Connexion réelle : Firebase Authentication + profil dans Firestore
/// (collection utilisateurs, document = uid). Même interface que AuthService.
class FirebaseAuthService extends AuthService {
  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// Message prêt à afficher pour un code d'erreur Firebase Auth.
  /// Même texte pour "compte inconnu" et "mauvais mot de passe".
  static String messagePourCode(String code) {
    switch (code) {
      case 'user-disabled':
        return 'Ce compte est désactivé. Contactez l’administrateur.';
      case 'network-request-failed':
        return 'Pas de connexion au réseau. Vérifiez votre Internet.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez dans quelques minutes.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-email':
      default:
        return 'E-mail ou mot de passe incorrect.';
    }
  }

  Future<Utilisateur?> _chargerProfil(String uid) async {
    final doc = await _db.collection('utilisateurs').doc(uid).get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return Utilisateur.fromMap(doc.id, data);
  }

  @override
  Future<Utilisateur> seConnecter(String email, String motDePasse) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: motDePasse,
      );
      final profil = await _chargerProfil(cred.user!.uid);

      if (profil == null) {
        await _auth.signOut();
        throw const AuthException(
            'Profil introuvable. Contactez l’administrateur.');
      }
      if (!profil.actif) {
        await _auth.signOut();
        throw const AuthException(
            'Ce compte est désactivé. Contactez l’administrateur.');
      }
      definirUtilisateur(profil);
      return profil;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(messagePourCode(e.code));
    } on FirebaseException {
      await _auth.signOut();
      throw const AuthException(
          'Impossible de lire votre profil (réseau ou droits d’accès).');
    } catch (_) {
      await _auth.signOut();
      throw const AuthException(
          'Profil utilisateur invalide. Contactez l’administrateur.');
    }
  }

  @override
  void seDeconnecter() {
    unawaited(_auth.signOut());
    super.seDeconnecter();
  }

  @override
  Future<void> restaurerSession() async {
    final courant = _auth.currentUser;
    if (courant == null) return;

    // Les sessions anonymes ne servent qu'au déblocage de P2.
    if (courant.isAnonymous) {
      await _auth.signOut();
      return;
    }
    try {
      final profil = await _chargerProfil(courant.uid);
      if (profil == null || !profil.actif) {
        await _auth.signOut();
        return;
      }
      definirUtilisateur(profil);
    } catch (_) {
      // Pas de réseau, par exemple : on reste sur l'écran de connexion.
    }
  }

  @override
  Future<void> envoyerReinitialisation(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'network-request-failed':
        case 'too-many-requests':
          throw AuthException(messagePourCode(e.code));
        default:
          // user-not-found, invalid-email... : on ne dit rien,
          // pour ne pas révéler quels e-mails existent.
          return;
      }
    }
  }
    /// Relit le profil : si le compte a été supprimé ou désactivé, déconnecte.
  /// Renvoie true si la session reste valide.
  Future<bool> verifierSession() async {
    final courant = _auth.currentUser;
    if (courant == null) return false;
    try {
      final profil = await _chargerProfil(courant.uid);
      if (profil == null || !profil.actif) {
        seDeconnecter();
        return false;
      }
      return true;
    } catch (_) {
      return true; // pas de réseau : on ne déconnecte pas à tort
    }
  }
}
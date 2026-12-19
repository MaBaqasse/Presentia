import 'package:flutter/foundation.dart';

import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:flutter/foundation.dart';

/// Erreur de connexion, avec un message pret a afficher a l'utilisateur.
class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// Garde en memoire l'utilisateur connecte.
/// Semaine 1 : connexion simulee avec MockData.
/// Semaine 2 : le contenu sera remplace par Firebase Authentication,
/// sans changer les methodes ci-dessous.
///
/// Utilisation dans un ecran :
///   final user = context.read<AuthService>().utilisateur;      // lire une fois
///   final user = context.watch<AuthService>().utilisateur;     // se mettre a jour
class AuthService extends ChangeNotifier {
  Utilisateur? _utilisateur;

  /// L'utilisateur connecte, ou null si personne n'est connecte.
  Utilisateur? get utilisateur => _utilisateur;

  bool get estConnecte => _utilisateur != null;

    /// Pour les classes filles (version Firebase) : fixe l'utilisateur connecté.
  @protected
  void definirUtilisateur(Utilisateur? utilisateur) {
    _utilisateur = utilisateur;
    notifyListeners();
  }

  /// Appelée une fois au lancement. La version simulée n'a rien à restaurer ;
  /// la version Firebase rouvre la session de la personne déjà connectée.
  Future<void> restaurerSession() async {}

    /// Envoie un e-mail de réinitialisation du mot de passe.
  /// Version simulée : attend un peu et ne fait rien.
  /// Ne révèle jamais si l'adresse correspond à un compte.
  Future<void> envoyerReinitialisation(String email) async {
    await Future.delayed(const Duration(milliseconds: 400));
  }

  /// Connecte l'utilisateur ou lance une [AuthException].
  Future<Utilisateur> seConnecter(String email, String motDePasse) async {
    await Future.delayed(const Duration(milliseconds: 400)); // simule le reseau

    final saisi = email.trim().toLowerCase();
    Utilisateur? compte;
    for (final u in MockData.utilisateurs) {
      if (u.email.toLowerCase() == saisi) {
        compte = u;
        break;
      }
    }

    // Meme message pour "compte inconnu" et "mauvais mot de passe".
    if (compte == null || motDePasse != MockData.motDePasseTest) {
      throw const AuthException('E-mail ou mot de passe incorrect.');
    }
    if (!compte.actif) {
      throw const AuthException(
          'Ce compte est désactivé. Contactez l’administrateur.');
    }

    _utilisateur = compte;
    notifyListeners();
    return compte;
  }

  void seDeconnecter() {
    _utilisateur = null;
    notifyListeners();
  }

  /// Vérifie si la session est toujours valide.
  Future<bool> verifierSession() async => estConnecte;
}
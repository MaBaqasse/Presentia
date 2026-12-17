import 'package:flutter_test/flutter_test.dart';

import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/firebase_auth_service.dart';

void main() {
  test('Connexion reussie pour chaque role', () async {
    final auth = AuthService();
    expect(auth.estConnecte, false);

    final admin = await auth.seConnecter('admin@univ.ma', MockData.motDePasseTest);
    expect(admin.role, Role.admin);
    expect(auth.utilisateur?.email, 'admin@univ.ma');

    final ens = await auth.seConnecter('enseignant1@univ.ma', MockData.motDePasseTest);
    expect(ens.role, Role.enseignant);

    final etu = await auth.seConnecter('etudiant1@univ.ma', MockData.motDePasseTest);
    expect(etu.role, Role.etudiant);
  });

  test('E-mail avec majuscules et espaces accepte', () async {
    final auth = AuthService();
    final u = await auth.seConnecter('  ADMIN@univ.ma ', MockData.motDePasseTest);
    expect(u.email, 'admin@univ.ma');
  });

  test('Compte inconnu ou mauvais mot de passe refuse', () async {
    final auth = AuthService();
    await expectLater(
        auth.seConnecter('inconnu@univ.ma', MockData.motDePasseTest),
        throwsA(isA<AuthException>()));
    await expectLater(auth.seConnecter('admin@univ.ma', 'mauvais'),
        throwsA(isA<AuthException>()));
    expect(auth.estConnecte, false);
  });

  test('Compte desactive refuse', () async {
    final auth = AuthService();
    await expectLater(
        auth.seConnecter('etudiant7@univ.ma', MockData.motDePasseTest),
        throwsA(isA<AuthException>()));
    expect(auth.estConnecte, false);
  });

  test('Deconnexion', () async {
    final auth = AuthService();
    await auth.seConnecter('admin@univ.ma', MockData.motDePasseTest);
    auth.seDeconnecter();
    expect(auth.estConnecte, false);
    expect(auth.utilisateur, isNull);
  });

    test('Firebase : messages d\'erreur, sans révéler quel e-mail existe', () {
    final inconnu = FirebaseAuthService.messagePourCode('user-not-found');
    final mauvais = FirebaseAuthService.messagePourCode('wrong-password');
    final identifiants = FirebaseAuthService.messagePourCode('invalid-credential');
    expect(inconnu, mauvais);
    expect(inconnu, identifiants);
    expect(FirebaseAuthService.messagePourCode('user-disabled'), contains('désactivé'));
    expect(FirebaseAuthService.messagePourCode('network-request-failed'), contains('réseau'));
  });

    test('Réinitialisation simulée : aucune erreur, même pour un e-mail inconnu', () async {
    final auth = AuthService();
    await auth.envoyerReinitialisation('admin@univ.ma');
    await auth.envoyerReinitialisation('inconnu@nulle-part.ma');
    expect(auth.estConnecte, false);
  });
}
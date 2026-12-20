import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/services/auth_service.dart';

Future<AuthService> connecte(WidgetTester tester, String email) async {
  final auth = AuthService();
  await tester.runAsync(() => auth.seConnecter(email, MockData.motDePasseTest));
  return auth;
}

Future<void> ouvrir(WidgetTester tester, AuthService auth, String route) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthService>.value(
      value: auth,
      child: MaterialApp(
        routes: AppRoutes.routes,
        initialRoute: route,
      ),
    ),
  );
  await tester.pump();
}

void main() {
  test('Toutes les routes protégées sont dans la table des rôles', () {
    final protegees = AppRoutes.rolesAutorises.keys.toSet();
    final publiques = {AppRoutes.login, AppRoutes.motDePasseOublie};
    for (final nom in AppRoutes.routes.keys) {
      expect(protegees.contains(nom) || publiques.contains(nom), true,
          reason: 'Route sans règle de rôle : $nom');
    }
  });

  test('Chaque rôle arrive sur une route qui lui est autorisée', () {
    for (final r in Role.values) {
      expect(AppRoutes.rolesAutorises[AppRoutes.accueilPour(r)], contains(r));
    }
  });

  testWidgets('Étudiant sur une route admin : Accès refusé', (tester) async {
    final auth = await connecte(tester, 'etudiant1@univ.ma');
    await ouvrir(tester, auth, AppRoutes.comptes);
    expect(find.text('Accès refusé'), findsOneWidget);
  });

  testWidgets('Enseignant sur une route étudiant : Accès refusé', (tester) async {
    final auth = await connecte(tester, 'enseignant1@univ.ma');
    await ouvrir(tester, auth, AppRoutes.mesAbsences);
    expect(find.text('Accès refusé'), findsOneWidget);
  });
}
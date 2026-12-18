import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/widgets/vide_view.dart';

void main() {
  test('Erreurs Firebase Auth', () {
    final mauvais = messageErreur(FirebaseAuthException(code: 'invalid-credential'));
    expect(mauvais, messageErreur(FirebaseAuthException(code: 'wrong-password')));
    expect(messageErreur(FirebaseAuthException(code: 'network-request-failed')),
        contains('réseau'));
    expect(messageErreur(FirebaseAuthException(code: 'too-many-requests')),
        contains('tentatives'));
  });

  test('permission-denied et index manquant', () {
    expect(
        messageErreur(FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied')),
        contains('Accès refusé'));
    expect(
        messageErreur(FirebaseException(plugin: 'cloud_firestore', code: 'failed-precondition')),
        contains('index'));
  });

  test('API, délai, réseau, inconnu', () {
    expect(messageErreur(const ApiException('Vidéo illisible.')), 'Vidéo illisible.');
    expect(messageErreur(TimeoutException('x')), contains('trop de temps'));
    expect(messageErreur(const SocketException('x')), contains('réseau'));
    expect(messageErreur(StateError('secret technique')),
        isNot(contains('secret technique')));
  });

  testWidgets('ErreurView : bouton Réessayer', (tester) async {
    var appels = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ErreurView(
            erreur: const ApiException('Serveur injoignable.'),
            onRetry: () => appels++),
      ),
    ));
    expect(find.text('Serveur injoignable.'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    expect(appels, 1);
  });

  testWidgets('VideView affiche son message', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: VideView(message: 'Aucune séance.'))));
    expect(find.text('Aucune séance.'), findsOneWidget);
  });
}
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/services/comptes_api.dart';

/// Réponse JSON en UTF-8 (sinon les accents seraient encodés en latin1).
http.Response json(int statut, Map<String, dynamic> corps) => http.Response.bytes(
      utf8.encode(jsonEncode(corps)),
      statut,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ApiClient clientDe(MockClient mock) => ApiClient(
      client: mock,
      jeton: ({bool forcer = false}) async => 'jeton-test',
      baseUrl: () => 'http://serveur-test',
    );

final photo = Uint8List.fromList([1, 2, 3, 4]);

void main() {
  tearDown(() => ComptesApi.client = ApiClient.instance);

  group('1. bonne photo', () {
    test('création : résultat lu, jeton et photo envoyés', () async {
      late http.Request vue;
      ComptesApi.client = clientDe(MockClient((req) async {
        vue = req;
        return json(200, {
          'id': 'uid1',
          'motDePasse': 'abc123XYZ0',
          'visageEnregistre': true,
        });
      }));

      final r = await ComptesApi.creer(
        prenom: 'Test',
        nom: 'Ui',
        email: 'test.ui1@univ.ma',
        role: 'etudiant',
        groupeId: 'g1',
        photo: photo,
      );

      expect(r.id, 'uid1');
      expect(r.motDePasse, 'abc123XYZ0');
      expect(r.visageEnregistre, isTrue);
      expect(vue.url.path, '/comptes/creer');
      expect(vue.headers['Authorization'], 'Bearer jeton-test');
      final corps = latin1.decode(vue.bodyBytes);
      expect(corps, contains('name="photo"'));
      expect(corps, contains('name="groupe_id"'));
    });

    test('vérification : photo valide donne null', () async {
      ComptesApi.client =
          clientDe(MockClient((_) async => json(200, {'ok': true})));
      expect(await ComptesApi.verifierPhoto(photo), isNull);
    });
  });

  group('2. photo déjà utilisée (409)', () {
    const message = 'Cette photo correspond déjà à un autre compte.';

    test('création : le message du serveur arrive tel quel', () async {
      ComptesApi.client =
          clientDe(MockClient((_) async => json(409, {'detail': message})));
      expect(
        () => ComptesApi.creer(
            prenom: 'A', nom: 'B', email: 'a@b.ma', role: 'etudiant', photo: photo),
        throwsA(isA<ComptesException>().having((e) => e.message, 'message', message)),
      );
    });

    test('modification : même message', () async {
      ComptesApi.client =
          clientDe(MockClient((_) async => json(409, {'detail': message})));
      expect(
        () => ComptesApi.modifier(uid: 'u1', prenom: 'A', nom: 'B', photo: photo),
        throwsA(isA<ComptesException>().having((e) => e.message, 'message', message)),
      );
    });
  });

  group('3. photo refusée (422)', () {
    test('vérification : renvoie le message de refus', () async {
      ComptesApi.client = clientDe(MockClient((_) async =>
          json(422, {'detail': 'La photo est floue. Utilisez une photo nette.'})));
      expect(await ComptesApi.verifierPhoto(photo),
          'La photo est floue. Utilisez une photo nette.');
    });

    test('création : le refus est levé, rien n\'est créé', () async {
      ComptesApi.client = clientDe(MockClient((_) async => json(422, {
            'detail': 'Aucun visage détecté. Utilisez une photo de face, bien éclairée.'
          })));
      expect(
        () => ComptesApi.creer(
            prenom: 'A', nom: 'B', email: 'a@b.ma', role: 'etudiant', photo: photo),
        throwsA(isA<ComptesException>().having(
            (e) => e.message, 'message', startsWith('Aucun visage détecté'))),
      );
    });

    test('photo absente pour un étudiant', () async {
      ComptesApi.client = clientDe(MockClient((_) async =>
          json(422, {'detail': 'Une photo du visage est obligatoire pour un étudiant.'})));
      expect(
        () => ComptesApi.creer(
            prenom: 'A', nom: 'B', email: 'a@b.ma', role: 'etudiant'),
        throwsA(isA<ComptesException>().having(
            (e) => e.message, 'message', contains('obligatoire'))),
      );
    });
  });

  group('4. serveur arrêté', () {
    test('création : message « injoignable »', () async {
      ComptesApi.client = clientDe(MockClient((_) async {
        throw const SocketException('connexion refusée');
      }));
      expect(
        () => ComptesApi.creer(
            prenom: 'A', nom: 'B', email: 'a@b.ma', role: 'etudiant', photo: photo),
        throwsA(isA<ComptesException>()
            .having((e) => e.message, 'message', contains('Serveur injoignable'))),
      );
    });

    test('vérification : message + « impossible de vérifier la photo »', () async {
      ComptesApi.client = clientDe(MockClient((_) async {
        throw const SocketException('connexion refusée');
      }));
      final m = await ComptesApi.verifierPhoto(photo);
      expect(m, contains('Serveur injoignable'));
      expect(m, contains('impossible de vérifier la photo'));
    });
  });

  group('droits et actions', () {
    test('403 : le texte du serveur est conservé', () async {
      ComptesApi.client = clientDe(MockClient(
          (_) async => json(403, {'detail': 'Réservé à l\'administrateur.'})));
      expect(
        () => ComptesApi.desactiver('u1'),
        throwsA(isA<ComptesException>()
            .having((e) => e.message, 'message', 'Réservé à l\'administrateur.')),
      );
    });

    test('désactiver, réactiver et réinitialiser appellent les bonnes routes',
        () async {
      final chemins = <String>[];
      ComptesApi.client = clientDe(MockClient((req) async {
        chemins.add(req.url.path);
        return json(200, {'ok': true, 'motDePasse': 'nouveauMdp1'});
      }));

      await ComptesApi.desactiver('u1');
      await ComptesApi.reactiver('u1');
      final mdp = await ComptesApi.reinitialiser('u1');

      expect(chemins, [
        '/comptes/u1/desactiver',
        '/comptes/u1/reactiver',
        '/comptes/u1/reinitialiser',
      ]);
      expect(mdp, 'nouveauMdp1');
    });
  });
}
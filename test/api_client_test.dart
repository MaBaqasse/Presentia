import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:presentia/core/api/api_client.dart';

ApiClient client(MockClient mock, FournisseurJeton jeton) =>
    ApiClient(client: mock, jeton: jeton, baseUrl: () => 'http://test');

http.Response json(int statut, Object corps) => http.Response(
    jsonEncode(corps), statut,
    headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  test('Ajoute le jeton Bearer', () async {
    String? recu;
    final c = client(MockClient((req) async {
      recu = req.headers['authorization'];
      return json(200, {'ok': true});
    }), ({bool forcer = false}) async => 'abc');

    final rep = await c.get('/sante');
    expect(rep['ok'], true);
    expect(recu, 'Bearer abc');
  });

  test('401 : un jeton frais est demandé, une seule fois', () async {
    final forces = <bool>[];
    final c = client(MockClient((req) async {
      return req.headers['authorization'] == 'Bearer neuf'
          ? json(200, {'ok': true})
          : json(401, {'detail': 'Session invalide.'});
    }), ({bool forcer = false}) async {
      forces.add(forcer);
      return forcer ? 'neuf' : 'vieux';
    });

    expect((await c.post('/x'))['ok'], true);
    expect(forces, [false, true]);
  });

  test('Le texte de detail (409, 422) est transmis tel quel', () async {
    final c = client(MockClient((req) async =>
        json(409, {'detail': 'Cette photo correspond déjà à un autre compte.'})),
        ({bool forcer = false}) async => 'abc');

    expect(
      () => c.post('/comptes/creer'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message',
          'Cette photo correspond déjà à un autre compte.')),
    );
  });

  test('Le champ message de /appel-visage est lu aussi', () async {
    final c = client(MockClient((req) async => json(422,
        {'erreur': 'video_illisible', 'message': 'Vidéo illisible.'})),
        ({bool forcer = false}) async => 'abc');

    expect(
      () => c.post('/appel-visage'),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', 'Vidéo illisible.')),
    );
  });
}
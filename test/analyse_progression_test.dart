import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:presentia/core/widgets/analyse_progression.dart';

void main() {
  testWidgets('Le temps écoulé et les étapes avancent', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: AnalyseProgression(dureeParEtape: Duration(seconds: 2)),
      ),
    ));
    expect(find.text('Envoi de la vidéo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Détection des visages'), findsOneWidget);
    expect(find.textContaining('3 s'), findsOneWidget);
    // Retire le widget pour arrêter le Timer.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
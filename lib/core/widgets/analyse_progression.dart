import 'dart:async';

import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

/// Indicateur d'analyse : temps écoulé et étapes, pour qu'on ne croie pas à un blocage.
/// Exemple : body: const AnalyseProgression(etapes: ['Envoi de la vidéo', 'Détection des visages', 'Comparaison'])
class AnalyseProgression extends StatefulWidget {
  const AnalyseProgression({
    super.key,
    this.etapes = const ['Envoi de la vidéo', 'Détection des visages', 'Comparaison avec les photos'],
    this.dureeParEtape = const Duration(seconds: 8),
  });

  final List<String> etapes;
  final Duration dureeParEtape;

  @override
  State<AnalyseProgression> createState() => _AnalyseProgressionState();
}

class _AnalyseProgressionState extends State<AnalyseProgression> {
  late final Timer _timer;
  int _secondes = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secondes++);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courante = (_secondes / widget.dureeParEtape.inSeconds)
        .floor()
        .clamp(0, widget.etapes.length - 1);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Anneau(ecart: 10, child: _Radar()),
            const SizedBox(height: 24),
            for (var i = 0; i < widget.etapes.length; i++)
              Entree(
                rang: i,
                child: _etape(i, courante),
              ),
            const SizedBox(height: 14),
            Text('Analyse en cours… $_secondes s',
                style: TextStyle(
                    color: C.doux, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Cela peut prendre un moment.',
                style: TextStyle(color: C.doux, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _etape(int i, int courante) {
    final active = i <= courante;
    return CarteVerre(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? C.violet : C.lav,
          ),
          child: i < courante
              ? const Icon(Icons.check, size: 18, color: Colors.white)
              : Text('${i + 1}',
                  style: TextStyle(
                      color: active ? Colors.white : C.violetFonce,
                      fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(widget.etapes[i],
              style: TextStyle(
                  color: C.texte,
                  fontWeight:
                      i == courante ? FontWeight.w800 : FontWeight.w500)),
        ),
      ]),
    );
  }
}

/// Balayage radar autour d'un visage.
class _Radar extends StatelessWidget {
  const _Radar();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 200,
        height: 200,
        child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(
            child: Boucle(
              duree: const Duration(milliseconds: 2400),
              builder: (context, t) => Transform.rotate(
                angle: 6.28318530718 * t,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: C.trait),
                    gradient: SweepGradient(colors: [
                      C.violet.withValues(alpha: 0),
                      C.violet.withValues(alpha: 0),
                      C.violet.withValues(alpha: 0.6),
                    ], stops: const [
                      0,
                      0.6,
                      1
                    ]),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: 112,
            height: 112,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: C.carte,
                    boxShadow: ombreCarte),
            child: Icon(Icons.face_outlined,
                size: 58, color: C.violetFonce),
          ),
        ]),
      );
}

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';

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
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(height: 20),
            Text(widget.etapes[courante],
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Analyse en cours… $_secondes s',
                style: const TextStyle(color: AppColors.neutral)),
            const SizedBox(height: 4),
            const Text('Cela peut prendre une minute.',
                style: TextStyle(color: AppColors.neutral, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
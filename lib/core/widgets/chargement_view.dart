import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

/// Indicateur de chargement centré, avec un texte facultatif.
/// Exemple : body: const ChargementView(message: 'Analyse en cours...')
class ChargementView extends StatelessWidget {
  const ChargementView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Anneau(
            child: Pulsation(
              child: SizedBox(
                width: 46,
                height: 46,
                child: CircularProgressIndicator(
                    color: C.violet, strokeWidth: 5),
              ),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: C.doux, fontWeight: FontWeight.w700)),
          ],
        ],
      ),
    );
  }
}
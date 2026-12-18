import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';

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
          const CircularProgressIndicator(color: AppColors.primary),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message!, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
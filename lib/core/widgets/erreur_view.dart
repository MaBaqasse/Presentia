import 'package:flutter/material.dart';

import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';

/// Erreur lisible, avec un bouton « Réessayer » facultatif.
/// Exemple : ErreurView(erreur: snapshot.error!, onRetry: _recharger)
class ErreurView extends StatelessWidget {
  const ErreurView({super.key, required this.erreur, this.onRetry});

  final Object erreur;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56, color: AppColors.absent),
            const SizedBox(height: 12),
            Text(messageErreur(erreur), textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              CustomButton(
                label: 'Réessayer',
                icon: Icons.refresh,
                fullWidth: false,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';

import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/design.dart';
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
            Secousse(
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                    color: C.erreurFond, shape: BoxShape.circle),
                child: Icon(Icons.error_outline,
                    size: 44, color: C.erreur),
              ),
            ),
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
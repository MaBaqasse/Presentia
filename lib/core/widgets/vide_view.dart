import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

/// Message affiché quand une liste est vide.
/// Exemple : const VideView(message: 'Aucune séance aujourd’hui.')
class VideView extends StatelessWidget {
  const VideView({
    super.key,
    required this.message,
    this.icone = Icons.inbox_outlined,
  });

  final String message;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flottant(
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                    color: C.lav, shape: BoxShape.circle),
                child: Icon(icone, size: 44, color: C.violet),
              ),
            ),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: C.doux, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
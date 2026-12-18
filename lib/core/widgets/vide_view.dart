import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';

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
            Icon(icone, size: 56, color: AppColors.neutral),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.neutral)),
          ],
        ),
      ),
    );
  }
}
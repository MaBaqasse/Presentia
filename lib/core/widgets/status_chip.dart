import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';

enum StatusType { present, absent, pending, neutral }

/// Pastille colorée pour un statut (vert, rouge, orange, gris).
/// Exemple : StatusChip(type: StatusType.present)
/// Le texte par défaut est « Présent », « Absent », « En attente » ou
/// « Non traité » ; on peut le changer :
///   StatusChip(type: StatusType.pending, label: 'À vérifier')
///   StatusChip(type: StatusType.present, label: 'Acceptée')
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.type, this.label});

  final StatusType type;
  final String? label;

  Color get _color => switch (type) {
        StatusType.present => AppColors.present,
        StatusType.absent => AppColors.absent,
        StatusType.pending => AppColors.pending,
        StatusType.neutral => AppColors.neutral,
      };

  String get _defaultLabel => switch (type) {
        StatusType.present => 'Présent',
        StatusType.absent => 'Absent',
        StatusType.pending => 'En attente',
        StatusType.neutral => 'Non traité',
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color),
      ),
      child: Text(
        label ?? _defaultLabel,
        style: TextStyle(
          color: _color,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }
}
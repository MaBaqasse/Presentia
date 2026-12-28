import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/design.dart';

enum StatusType { present, absent, pending, neutral }

/// Pastille pour un statut.
/// Exemple : StatusChip(type: StatusType.present)
/// Le texte par défaut est « Présent », « Absent », « En attente » ou
/// « Non traité » ; on peut le changer :
///   StatusChip(type: StatusType.pending, label: 'À vérifier')
///   StatusChip(type: StatusType.present, label: 'Acceptée')
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.type, this.label});

  final StatusType type;
  final String? label;

  String get _defaultLabel => switch (type) {
        StatusType.present => 'Présent',
        StatusType.absent => 'Absent',
        StatusType.pending => 'En attente',
        StatusType.neutral => 'Non traité',
      };

  IconData get _icone => switch (type) {
        StatusType.present => Icons.check,
        StatusType.absent => Icons.close,
        StatusType.pending => Icons.schedule,
        StatusType.neutral => Icons.remove,
      };

  @override
  Widget build(BuildContext context) {
    return Puce(
      label ?? _defaultLabel,
      forte: type == StatusType.present,
      icone: _icone,
    );
  }
}

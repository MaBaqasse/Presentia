import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';

/// Affiche chargement, erreur ou contenu selon l'état d'un AsyncSnapshot.
/// Exemple :
///   StreamBuilder<List<Seance>>(
///     stream: ...,
///     builder: (context, snap) => EtatAsync<List<Seance>>(
///       snapshot: snap,
///       onRetry: _recharger,
///       builder: (seances) => seances.isEmpty
///           ? const VideView(message: 'Aucune séance.')
///           : ListView(...),
///     ),
///   )
class EtatAsync<T> extends StatelessWidget {
  const EtatAsync({
    super.key,
    required this.snapshot,
    required this.builder,
    this.onRetry,
    this.messageChargement,
  });

  final AsyncSnapshot<T> snapshot;
  final Widget Function(T donnees) builder;
  final VoidCallback? onRetry;
  final String? messageChargement;

  @override
  Widget build(BuildContext context) {
    if (snapshot.hasError) {
      return ErreurView(erreur: snapshot.error!, onRetry: onRetry);
    }
    if (!snapshot.hasData) {
      return ChargementView(message: messageChargement);
    }
    return builder(snapshot.data as T);
  }
}
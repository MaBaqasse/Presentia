import 'package:cloud_firestore/cloud_firestore.dart';

/// Lit une date venant de Firestore : Timestamp (nouveau format),
/// texte ISO (ancien format) ou DateTime.
DateTime lireDate(dynamic valeur) {
  if (valeur is Timestamp) return valeur.toDate();
  if (valeur is DateTime) return valeur;
  if (valeur is String) return DateTime.parse(valeur);
  throw ArgumentError('Date illisible : $valeur (${valeur.runtimeType})');
}

/// Écrit une date pour Firestore.
Timestamp ecrireDate(DateTime date) => Timestamp.fromDate(date);
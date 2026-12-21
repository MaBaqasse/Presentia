import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Affiche un mot de passe généré, une seule fois.
Future<void> afficherMotDePasse(
  BuildContext context, {
  required String titre,
  required String email,
  required String motDePasse,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(email),
          const SizedBox(height: 12),
          SelectableText(
            motDePasse,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 1),
          ),
          const SizedBox(height: 12),
          const Text(
            'Notez-le maintenant : il ne sera plus affiché. '
            'Transmettez-le à la personne de manière sécurisée.',
            style: TextStyle(fontSize: 13),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: motDePasse)),
          child: const Text('Copier'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text("J'ai noté le mot de passe"),
        ),
      ],
    ),
  );
}
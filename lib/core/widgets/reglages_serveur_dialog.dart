import 'package:flutter/material.dart';

import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/config/app_config.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/theme/app_colors.dart';

/// Boîte de réglage du serveur (adresse, test, mode hors ligne).
/// Ouverte par un appui long sur le logo de l'écran de connexion.
Future<void> afficherReglagesServeur(BuildContext context) {
  final ctrl = TextEditingController(text: AppConfig.apiBaseUrl);
  var horsLigne = AppConfig.modeHorsLigne;
  String? resultat;
  var ok = false;
  var teste = false;

  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Réglages du serveur'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Adresse du serveur',
                  hintText: 'http://192.168.1.20:8000',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mode hors ligne'),
                subtitle: const Text(
                    'Réponse enregistrée si le serveur est injoignable'),
                value: horsLigne,
                onChanged: (v) => setState(() => horsLigne = v),
              ),
              if (resultat != null) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Icon(ok ? Icons.check_circle : Icons.error_outline,
                      color: ok ? AppColors.present : AppColors.absent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(resultat!)),
                ]),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await AppConfig.reinitialiserAdresse();
              ctrl.text = AppConfig.apiBaseUrl;
              setState(() {
                resultat = 'Adresse par défaut rétablie.';
                ok = true;
              });
            },
            child: const Text('Par défaut'),
          ),
          TextButton(
            onPressed: teste
                ? null
                : () async {
                    final valide = await AppConfig.definirAdresse(ctrl.text);
                    await AppConfig.definirModeHorsLigne(horsLigne);
                    if (!valide) {
                      setState(() {
                        resultat = 'Adresse invalide.';
                        ok = false;
                      });
                      return;
                    }
                    ctrl.text = AppConfig.apiBaseUrl;
                    setState(() {
                      teste = true;
                      resultat = 'Test en cours...';
                      ok = false;
                    });
                    try {
                      await ApiClient.instance
                          .get('/sante', delai: const Duration(seconds: 5));
                      setState(() {
                        resultat = 'Serveur joignable.';
                        ok = true;
                      });
                    } catch (e) {
                      setState(() {
                        resultat = messageErreur(e);
                        ok = false;
                      });
                    }
                    setState(() => teste = false);
                  },
            child: const Text('Enregistrer et tester'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    ),
  );
}
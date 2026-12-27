import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/seance_service.dart';

String formaterDate(DateTime d) => '${'${d.day}'.padLeft(2, '0')}/'
    '${'${d.month}'.padLeft(2, '0')}/${d.year}';

class SeancesScreen extends StatefulWidget {
  const SeancesScreen({super.key});
  @override
  State<SeancesScreen> createState() => _SeancesScreenState();
}

class _SeancesScreenState extends State<SeancesScreen> {
  late Future<List<Map<String, String>>> _noms = _chargerNoms();
  Stream<List<Seance>>? _flux;
  bool _generation = false;

  Future<List<Map<String, String>>> _chargerNoms() => Future.wait([
        SeanceService.noms('modules'),
        SeanceService.noms('groupes'),
      ]);

  void _recharger() => setState(() {
        _noms = _chargerNoms();
        _flux = null;
      });

  Future<void> _generer(String enseignantId) async {
    setState(() => _generation = true);
    String message;
    try {
      final nb = await SeanceService.genererSeancesDeTest(enseignantId);
      message = nb == 0
          ? "Aucune affectation pour cet enseignant (à créer avec P2)."
          : '$nb séances créées.';
    } catch (e) {
      message = messageErreur(e);
    }
    if (!mounted) return;
    setState(() => _generation = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final enseignantId = context.read<AuthService>().utilisateur?.id ?? '';

    return DecorP3(
        child: Scaffold(
      appBar: const BarreP3(
        titre: 'Mes séances',
        sousTitre: 'Appels et présences',
        actions: [MenuCompteP3()],
      ),
      body: Largeur(
        child: FutureBuilder<List<Map<String, String>>>(
          future: _noms,
          builder: (context, noms) {
            if (noms.hasError) {
              return ErreurView(erreur: noms.error!, onRetry: _recharger);
            }
            if (!noms.hasData) {
              return const ChargementView();
            }
            final modules = noms.data![0];
            final groupes = noms.data![1];
            _flux ??= SeanceService.seancesDeEnseignant(enseignantId);
            return StreamBuilder<List<Seance>>(
              key: ObjectKey(_flux),
              stream: _flux,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErreurView(erreur: snap.error!, onRetry: _recharger);
                }
                if (!snap.hasData) {
                  return const ChargementView();
                }
                final seances = snap.data!;
                return ListView(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  children: [
                    if (seances.isEmpty) ...[
                      const EtatVide('Aucune séance'),
                      if (kDebugMode)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: CustomButton(
                            label: 'Générer des séances de test',
                            outlined: true,
                            isLoading: _generation,
                            onPressed: () => _generer(enseignantId),
                          ),
                        ),
                    ],
                    for (var i = 0; i < seances.length; i++) ...[
                      if (i == 0 || seances[i].date != seances[i - 1].date)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                          child: Text(formaterDate(seances[i].date),
                              style: const TextStyle(
                                  color: C.violet,
                                  fontWeight: FontWeight.bold)),
                        ),
                      Entree(
                        rang: i,
                        child: CarteVerre(
                          child: Row(children: [
                            const Halo(icone: Icons.event_note),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        '${modules[seances[i].moduleId] ?? seances[i].moduleId} – '
                                        '${groupes[seances[i].groupeId] ?? seances[i].groupeId}',
                                        style: const TextStyle(
                                            color: C.texte,
                                            fontWeight: FontWeight.bold)),
                                    Text(seances[i].horaire,
                                        style:
                                            const TextStyle(color: C.doux)),
                                  ]),
                            ),
                            const SizedBox(width: 8),
                            CustomButton(
                              label: 'Ouvrir',
                              fullWidth: false,
                              onPressed: () => Navigator.pushNamed(
                                  context, AppRoutes.feuilleAppel,
                                  arguments: seances[i].id),
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ),
    ));
  }
}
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

  /// TODO : logique d'ajout à faire dans une branche séparée.
  void _ajouterSeance() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
          content: Text('Ajout de séance : bientôt disponible.')));
  }

  @override
  Widget build(BuildContext context) {
    final enseignantId = context.read<AuthService>().utilisateur?.id ?? '';

    return DecorP3(
        child: Scaffold(
      appBar: const EnTete(
        titre: 'Mes séances',
        sousTitre: 'Appels et présences',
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
                      child: CustomButton(
                        label: 'Ajouter une séance',
                        icon: Icons.add,
                        onPressed: _ajouterSeance,
                      ),
                    ),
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
                    for (var i = 0; i < seances.length; i++)
                      Entree(
                        rang: i,
                        child: _carte(context, seances[i], modules, groupes),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    ));
  }

  Widget _carte(BuildContext context, Seance s, Map<String, String> modules,
      Map<String, String> groupes) {
    return CarteVerre(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      child: Row(children: [
        const Halo(icone: Icons.calendar_month_outlined),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                '${modules[s.moduleId] ?? s.moduleId} – '
                '${groupes[s.groupeId] ?? s.groupeId}',
                style: TextStyle(
                    color: C.texte,
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(formaterDate(s.date),
                style: TextStyle(
                    color: C.doux,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            Text(s.horaire,
                style: TextStyle(
                    color: C.doux,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(width: 8),
        CustomButton(
          label: 'Ouvrir',
          fullWidth: false,
          onPressed: () => Navigator.pushNamed(context, AppRoutes.feuilleAppel,
              arguments: s.id),
        ),
      ]),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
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

    return Scaffold(
      appBar: const EnseignantAppBar(
        titre: 'Mes séances',
        sousTitre: 'Appels et présences',
        avecCompte: true,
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
                    for (var i = 0; i < seances.length; i++)
                      TweenAnimationBuilder<double>(
                        key: ValueKey(seances[i].id),
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(
                            milliseconds: 400 + 120 * (i < 6 ? i : 6)),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, child) => Opacity(
                          opacity: v,
                          child: Transform.translate(
                              offset: Offset(0, 30 * (1 - v)), child: child),
                        ),
                        child: _CarteSeance(
                          titre:
                              '${modules[seances[i].moduleId] ?? seances[i].moduleId} – '
                              '${groupes[seances[i].groupeId] ?? seances[i].groupeId}',
                          date: formaterDate(seances[i].date),
                          horaire: seances[i].horaire,
                          ouvrir: () => Navigator.pushNamed(
                              context, AppRoutes.feuilleAppel,
                              arguments: seances[i].id),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _CarteSeance extends StatelessWidget {
  const _CarteSeance({
    required this.titre,
    required this.date,
    required this.horaire,
    required this.ouvrir,
  });

  final String titre, date, horaire;
  final VoidCallback ouvrir;

  @override
  Widget build(BuildContext context) {
    const gris = TextStyle(
        color: Color(0xFF7C6A9F), fontWeight: FontWeight.w600, height: 1.5);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: Color(0xFFE4DCFB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9FE),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.calendar_month_outlined,
                      color: Color(0xFF7C3AED)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titre,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2E1065))),
                      const SizedBox(height: 4),
                      Text(date, style: gris),
                      Text(horaire, style: gris),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            CustomButton(label: 'Ouvrir  ›', onPressed: ouvrir),
          ],
        ),
      ),
    );
  }
}

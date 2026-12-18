import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/seance_service.dart';

// Outils encore utilisés par la feuille d'appel et les réclamations
// (MockData), jusqu'à leur branchement sur Firestore.
String formaterDate(DateTime d) => '${'${d.day}'.padLeft(2, '0')}/'
    '${'${d.month}'.padLeft(2, '0')}/${d.year}';
String nomModule(String id) =>
    MockData.modules.firstWhere((m) => m.id == id).nom;
String nomGroupe(String id) =>
    MockData.groupes.firstWhere((g) => g.id == id).nom;

class SeancesScreen extends StatefulWidget {
  const SeancesScreen({super.key});
  @override
  State<SeancesScreen> createState() => _SeancesScreenState();
}

class _SeancesScreenState extends State<SeancesScreen> {
  late final Future<List<Map<String, String>>> _noms = Future.wait([
    SeanceService.noms('modules'),
    SeanceService.noms('groupes'),
  ]);
  bool _generation = false;

  Future<void> _generer(String enseignantId) async {
    setState(() => _generation = true);
    String message;
    try {
      final nb = await SeanceService.genererSeancesDeTest(enseignantId);
      message = nb == 0
          ? "Aucune affectation pour cet enseignant (à créer avec P2)."
          : '$nb séances créées.';
    } catch (e) {
      message = 'Erreur : $e';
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
              return const EtatVide('Erreur de chargement des modules');
            }
            if (!noms.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final modules = noms.data![0];
            final groupes = noms.data![1];
            return StreamBuilder<List<Seance>>(
              stream: SeanceService.seancesDeEnseignant(enseignantId),
              builder: (context, snap) {
                if (snap.hasError) {
                  return EtatVide('Erreur : ${snap.error}');
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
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
                              style: styleTitre),
                        ),
                      Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: const Pastille(icone: Icons.event_note),
                          title: Text(
                              '${modules[seances[i].moduleId] ?? seances[i].moduleId} – '
                              '${groupes[seances[i].groupeId] ?? seances[i].groupeId}',
                              style: styleTitre),
                          subtitle: Text(seances[i].horaire),
                          trailing: CustomButton(
                            label: 'Ouvrir',
                            fullWidth: false,
                            onPressed: () => Navigator.pushNamed(
                                context, AppRoutes.feuilleAppel,
                                arguments: seances[i].id),
                          ),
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
    );
  }
}
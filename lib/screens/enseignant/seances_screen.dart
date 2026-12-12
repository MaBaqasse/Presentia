import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/auth_service.dart';

String formaterDate(DateTime d) => '${'${d.day}'.padLeft(2, '0')}/'
    '${'${d.month}'.padLeft(2, '0')}/${d.year}';
String nomModule(String id) =>
    MockData.modules.firstWhere((m) => m.id == id).nom;
String nomGroupe(String id) =>
    MockData.groupes.firstWhere((g) => g.id == id).nom;

class SeancesScreen extends StatelessWidget {
  const SeancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthService>().utilisateur;
    // 'u-ens1' sert seulement au test sans connexion.
    final seances = MockData.seancesDeEnseignant(user?.id ?? 'u-ens1')
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: const EnseignantAppBar(
        titre: 'Mes séances',
        sousTitre: 'Appels et présences',
        avecCompte: true,
      ),
      body: Largeur(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 10),
          children: [
            if (seances.isEmpty) const EtatVide('Aucune séance'),
            for (var i = 0; i < seances.length; i++) ...[
              if (i == 0 || seances[i].date != seances[i - 1].date)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: Text(formaterDate(seances[i].date), style: styleTitre),
                ),
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: const Pastille(icone: Icons.event_note),
                  title: Text(
                      '${nomModule(seances[i].moduleId)} – '
                      '${nomGroupe(seances[i].groupeId)}',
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
        ),
      ),
    );
  }
}
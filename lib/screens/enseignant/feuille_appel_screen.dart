import 'package:flutter/material.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/decor.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/screens/enseignant/seances_screen.dart';
import 'package:presentia/services/export_service.dart';
import 'package:presentia/services/seance_service.dart';

class _Donnees {
  final Seance seance;
  final String module;
  final String groupe;
  final List<Utilisateur> etudiants;
  _Donnees(this.seance, this.module, this.groupe, this.etudiants);
}

class FeuilleAppelScreen extends StatefulWidget {
  const FeuilleAppelScreen({super.key});
  @override
  State<FeuilleAppelScreen> createState() => _FeuilleAppelScreenState();
}

class _FeuilleAppelScreenState extends State<FeuilleAppelScreen> {
  String? _seanceId;
  Future<_Donnees?>? _donnees;
  Stream<List<Absence>>? _absences;
  final Map<String, StatutAbsence> _modifs = {}; // pas encore enregistrés
  bool _enregistrement = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seanceId == null) {
      _seanceId = AppRoutes.lireArgument<String>(context);
      _preparer();
    }
  }

  void _preparer() {
    _donnees = _charger(_seanceId!);
    _absences = SeanceService.absencesDeSeance(_seanceId!);
  }

  void _recharger() => setState(_preparer);

  Future<_Donnees?> _charger(String id) async {
    final seance = await SeanceService.seance(id);
    if (seance == null) return null;
    final noms = await Future.wait([
      SeanceService.noms('modules'),
      SeanceService.noms('groupes'),
    ]);
    final etudiants = await SeanceService.etudiantsDuGroupe(seance.groupeId);
    return _Donnees(
      seance,
      noms[0][seance.moduleId] ?? seance.moduleId,
      noms[1][seance.groupeId] ?? seance.groupeId,
      etudiants,
    );
  }

  String _libelle(StatutAbsence s) => switch (s) {
        StatutAbsence.present => 'Présent',
        StatutAbsence.absent => 'Absent',
        StatutAbsence.annulee => 'Annulée',
      };

  Future<void> _enregistrer(_Donnees d, Map<String, Absence> enregistres) async {
    setState(() => _enregistrement = true);
    final messager = ScaffoldMessenger.of(context);
    final navigateur = Navigator.of(context);
    final maintenant = DateTime.now();
    final aEcrire = <Absence>[];
    for (final e in d.etudiants) {
      if (!_modifs.containsKey(e.id) && enregistres.containsKey(e.id)) continue;
      aEcrire.add(Absence.creer(
        seanceId: d.seance.id,
        etudiantId: e.id,
        statut: _modifs[e.id] ?? StatutAbsence.present,
        methode: Methode.manuelle,
        date: maintenant,
      ));
    }
    try {
      await SeanceService.enregistrerFeuille(aEcrire);
      _modifs.clear();
      messager.showSnackBar(const SnackBar(content: Text('Feuille enregistrée')));
      navigateur.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _enregistrement = false);
      messager.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  Widget _ecran(String sousTitre, Widget corps) => Scaffold(
        appBar: EnseignantAppBar(titre: "Feuille d'appel", sousTitre: sousTitre),
        body: Largeur(child: corps),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Donnees?>(
      future: _donnees,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return _ecran('', const ChargementView());
        }
        if (snap.hasError) {
          return _ecran(
              '', ErreurView(erreur: snap.error!, onRetry: _recharger));
        }
        final d = snap.data;
        if (d == null) return _ecran('', const EtatVide('Séance introuvable'));

        return StreamBuilder<List<Absence>>(
          key: ObjectKey(_absences),
          stream: _absences,
          builder: (context, abs) {
            // Sans les absences, « Enregistrer » mettrait tout le monde présent.
            if (abs.hasError) {
              return _ecran(
                  '', ErreurView(erreur: abs.error!, onRetry: _recharger));
            }
            if (!abs.hasData) return _ecran('', const ChargementView());
            final enregistres = {
              for (final a in abs.data!) a.etudiantId: a
            };
            StatutAbsence statut(String id) =>
                _modifs[id] ?? enregistres[id]?.statut ?? StatutAbsence.present;
            final nbAbsents = d.etudiants
                .where((e) => statut(e.id) == StatutAbsence.absent)
                .length;
            final nbPresents = d.etudiants.length - nbAbsents;
            final titre = '${d.module} - ${d.groupe} - '
                '${formaterDate(d.seance.date)}';
            List<List<String>> lignes() => [
                  for (final e in d.etudiants)
                    [
                      e.nom,
                      e.prenom,
                      _libelle(statut(e.id)),
                      _modifs.containsKey(e.id)
                          ? 'manuelle'
                          : (enregistres[e.id]?.methode.name ?? 'manuelle'),
                    ]
                ];

            return _ecran(
              '${d.module} – ${d.groupe} – ${formaterDate(d.seance.date)}',
              Column(children: [
                Card(
                  margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _compteur(nbPresents, 'présents', _violet),
                          _compteur(nbAbsents, 'absents', _gris),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                            end: d.etudiants.isEmpty
                                ? 0
                                : nbPresents / d.etudiants.length),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => LinearProgressIndicator(
                          value: v,
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(10),
                          color: _violet,
                          backgroundColor: _lavande,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: _doux(Icons.picture_as_pdf_outlined,
                              'Exporter PDF', () {
                            ExportService.partagerPdf(titre, lignes(),
                                'feuille_${d.seance.id}.pdf');
                          }),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _doux(Icons.copy_outlined, 'Copier CSV',
                              () async {
                            final messager = ScaffoldMessenger.of(context);
                            await ExportService.copierCsv(lignes());
                            messager.showSnackBar(const SnackBar(
                                content: Text(
                                    'CSV copié : collez-le dans Excel')));
                          }),
                        ),
                      ]),
                    ]),
                  ),
                ),
                Expanded(
                  child: ListView(children: [
                    if (d.etudiants.isEmpty)
                      const EtatVide('Aucun étudiant dans ce groupe'),
                    for (final e in d.etudiants)
                      Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: degradeViolet),
                              child: Text('${e.prenom[0]}${e.nom[0]}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${e.nom} ${e.prenom}',
                                      style: styleTitre),
                                  const SizedBox(height: 6),
                                  AnimatedSwitcher(
                                    duration:
                                        const Duration(milliseconds: 250),
                                    transitionBuilder: (c, a) =>
                                        ScaleTransition(scale: a, child: c),
                                    child: _puce(statut(e.id),
                                        _libelle(statut(e.id))),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: statut(e.id) != StatutAbsence.absent,
                              activeTrackColor: _violet,
                              thumbColor:
                                  const WidgetStatePropertyAll(Colors.white),
                              thumbIcon: WidgetStateProperty.resolveWith(
                                  (etats) => Icon(
                                      etats.contains(WidgetState.selected)
                                          ? Icons.check
                                          : Icons.close,
                                      color: _violet)),
                              onChanged: (present) => setState(() =>
                                  _modifs[e.id] = present
                                      ? StatutAbsence.present
                                      : StatutAbsence.absent),
                            ),
                          ]),
                        ),
                      ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      Expanded(
                        child: CustomButton(
                          label: 'Vocal',
                          icon: Icons.mic_none,
                          outlined: true,
                          onPressed: () => Navigator.pushNamed(
                              context, AppRoutes.appelVocal,
                              arguments: d.seance.id),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          label: 'Visages',
                          icon: Icons.face_retouching_natural,
                          onPressed: () => Navigator.pushNamed(
                              context, AppRoutes.appelVisage,
                              arguments: d.seance.id),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    CustomButton(
                      label: 'Enregistrer',
                      isLoading: _enregistrement,
                      onPressed: () => _enregistrer(d, enregistres),
                    ),
                  ]),
                ),
              ]),
            );
          },
        );
      },
    );
  }
}

const _violet = Color(0xFF7C3AED);
const _lavande = Color(0xFFEDE9FE);
const _gris = Color(0xFF7C6A9F);

Widget _compteur(int n, String texte, Color couleur) => Text.rich(TextSpan(
      style: TextStyle(color: couleur, fontWeight: FontWeight.w700),
      children: [
        TextSpan(
            text: '$n ',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        TextSpan(text: texte),
      ],
    ));

Widget _doux(IconData icone, String texte, VoidCallback action) =>
    TextButton.icon(
      style: TextButton.styleFrom(
        backgroundColor: _lavande,
        minimumSize: const Size(0, 44),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icone, size: 18),
      label: FittedBox(child: Text(texte)),
      onPressed: action,
    );

Widget _puce(StatutAbsence s, String texte) {
  final absent = s == StatutAbsence.absent;
  final couleur = absent ? const Color(0xFF5B21B6) : Colors.white;
  return Container(
    key: ValueKey(s),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: absent ? _lavande : _violet,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(absent ? Icons.close : Icons.check, size: 13, color: couleur),
      const SizedBox(width: 4),
      Text(texte,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, color: couleur)),
    ]),
  );
}

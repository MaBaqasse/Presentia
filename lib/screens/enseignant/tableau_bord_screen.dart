import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/widgets/anneau_lumineux.dart';
import 'package:presentia/core/widgets/chiffre_cle.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/widgets/segments_seuil.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/suivi_service.dart';

String _jourMois(DateTime d) =>
    '${'${d.day}'.padLeft(2, '0')}/${'${d.month}'.padLeft(2, '0')}';

/// Tableau de bord : évolution des absences et étudiants les plus absents.
class TableauBordScreen extends StatefulWidget {
  const TableauBordScreen({super.key});
  @override
  State<TableauBordScreen> createState() => TableauBordScreenState();
}

class TableauBordScreenState extends State<TableauBordScreen> {
  Future<DonneesTableau>? _donnees;
  String _classe = ''; // '' = toutes les classes
  int _vue = 0; // 0 = évolution, 1 = étudiants
  int? _point; // séance touchée sur le graphique

  Future<DonneesTableau> _charger() => DonneesTableau.charger(
      context.read<AuthService>().utilisateur?.id ?? '');

  /// Appelée à chaque ouverture de l'onglet.
  void recharger() => setState(() {
        _donnees = _charger();
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _donnees ??= _charger();
  }

  @override
  Widget build(BuildContext context) => DecorP3(
        child: Scaffold(
          appBar: const EnTete(
            titre: 'Tableau de bord',
            sousTitre: 'Suivi des absences',
            retour: false,
          ),
          body: Largeur(
            child: FutureBuilder<DonneesTableau>(
              future: _donnees,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const ChargementView();
                }
                if (snap.hasError) {
                  return ErreurView(erreur: snap.error!, onRetry: recharger);
                }
                return _contenu(snap.data!);
              },
            ),
          ),
        ),
      );

  Widget _contenu(DonneesTableau d) {
    if (d.appels.isEmpty) return const EtatVide('Aucun appel enregistré');

    final classes = {for (final a in d.appels) a.classe}.toList()..sort();
    final classe = classes.contains(_classe) ? _classe : '';
    final appels = d.appels
        .where((a) => classe.isEmpty || a.classe == classe)
        .toList();

    final global = Bilan();
    // Un bilan par étudiant et par module, comme le seuil.
    final parEtudiant = <String, Bilan>{};
    for (final s in appels) {
      for (final a in s.lignes) {
        global.ajouter(a);
        parEtudiant
            .putIfAbsent('${a.etudiantId}|${s.seance.moduleId}', Bilan.new)
            .ajouter(a);
      }
    }
    final absents = parEtudiant.entries
        .where((e) => e.value.absences > 0)
        .toList()
      ..sort((a, b) => b.value.absences.compareTo(a.value.absences));
    // Les 5 premiers, plus tous ceux qui sont proches du seuil.
    final affiches = [
      for (var i = 0; i < absents.length; i++)
        if (i < 5 || absents[i].value.aSurveiller) absents[i]
    ];
    final derniers =
        appels.length > 7 ? appels.sublist(appels.length - 7) : appels;

    return RefreshIndicator(
      onRefresh: () async {
        recharger();
        await _donnees;
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (classes.length > 1)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  _puceClasse('', 'Toutes', classe),
                  for (final k in classes)
                    _puceClasse(k, d.libelleClasse(k), classe),
                ],
              ),
            ),
          Entree(child: _resume(global, appels.length)),
          Entree(
            rang: 1,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: SegmentGlissant<int>(
                plein: true,
                valeur: _vue,
                onChanged: (v) => setState(() => _vue = v),
                segments: const [
                  Segment(0, 'Évolution', Icons.show_chart),
                  Segment(1, 'Étudiants', Icons.people_outline),
                ],
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (enfant, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position:
                    Tween(begin: const Offset(0, 0.08), end: Offset.zero)
                        .animate(animation),
                child: enfant,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey('$_vue$classe'),
              child: _vue == 0
                  ? _evolution(d, derniers)
                  : _plusAbsents(d, affiches),
            ),
          ),
        ],
      ),
    );
  }

  Widget _puceClasse(String valeur, String label, String choisie) {
    final choisi = valeur == choisie;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: choisi,
        showCheckmark: false,
        selectedColor: C.violet,
        backgroundColor: C.carte,
        side: BorderSide(color: C.trait),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        labelStyle: TextStyle(
            color: choisi ? Colors.white : C.texte,
            fontWeight: FontWeight.bold),
        onSelected: (_) => setState(() {
          _classe = valeur;
          _point = null;
        }),
      ),
    );
  }

  Widget _resume(Bilan global, int nombre) => CarteVerre(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Column(children: [
            AnneauLumineux(global.taux, taille: 108),
            const SizedBox(height: 8),
            Text('Présence',
                style:
                    TextStyle(color: C.texte, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(width: 12),
          Expanded(child: ChiffreCle(nombre, 'appels')),
          Expanded(child: ChiffreCle(global.absences, 'absences')),
        ]),
      );

  /// Barres violettes sur fond blanc : toucher une barre la détaille.
  Widget _evolution(DonneesTableau d, List<SeanceAppel> appels) {
    final choisi = (_point != null && _point! < appels.length)
        ? _point!
        : appels.length - 1;
    final a = appels[choisi];
    var maximum = 1;
    for (final s in appels) {
      if (s.absents > maximum) maximum = s.absents;
    }
    return Column(children: [
      CarteVerre(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Column(children: [
          Text('Absents par séance',
              style: TextStyle(
                  color: C.texte,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < appels.length; i++)
              Expanded(
                child: _barre(appels[i], i, i == choisi, maximum),
              ),
          ]),
        ]),
      ),
      CarteVerre(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          const Halo(icone: Icons.calendar_month_outlined),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.libelleClasse(a.classe),
                  style:
                      TextStyle(color: C.texte, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                  '${_jourMois(a.seance.date)} · ${a.seance.horaire}\n'
                  '${a.absents} absent${a.absents > 1 ? 's' : ''} '
                  'sur ${a.lignes.length}',
                  style: TextStyle(color: C.doux, fontSize: 13)),
            ]),
          ),
        ]),
      ),
    ]);
  }

  Widget _barre(SeanceAppel a, int i, bool choisie, int maximum) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _point = i),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: choisie ? C.violet : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('${a.absents}',
                style: TextStyle(
                    color: choisie ? Colors.white : C.violetFonce,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 6),
          Container(
            width: 18,
            height: 130,
            alignment: Alignment.bottomCenter,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: a.absents / maximum),
              duration: Duration(milliseconds: 700 + 120 * i),
              curve: Curves.easeOutBack,
              builder: (context, v, _) => Container(
                height: (130 * v).clamp(8.0, 130.0).toDouble(),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: choisie
                        ? const [Color(0xFF9B63F5), Color(0xFF5B21B6)]
                        : const [Color(0xFFDDD0FF), Color(0xFFC4B5FD)],
                  ),
                  boxShadow: choisie
                      ? const [
                          BoxShadow(color: Color(0x667C3AED), blurRadius: 12)
                        ]
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(_jourMois(a.seance.date),
              style: TextStyle(
                  color: choisie ? C.violetFonce : C.doux,
                  fontSize: 10,
                  fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _plusAbsents(
      DonneesTableau d, List<MapEntry<String, Bilan>> affiches) {
    if (affiches.isEmpty) return const EtatVide('Aucune absence');
    return Column(children: [
      for (var i = 0; i < affiches.length; i++)
        Entree(
          key: ValueKey(affiches[i].key),
          rang: i,
          child:
              _etudiant(d, affiches[i].key.split('|'), affiches[i].value),
        ),
    ]);
  }

  /// [cle] : [id de l'étudiant, id du module].
  Widget _etudiant(DonneesTableau d, List<String> cle, Bilan b) {
    final nom = d.noms[cle[0]] ?? cle[0];
    final initiales = nom
        .split(' ')
        .where((m) => m.isNotEmpty)
        .take(2)
        .map((m) => m[0].toUpperCase())
        .join();
    return CarteVerre(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Halo(texte: initiales),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nom,
                style:
                    TextStyle(color: C.texte, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(d.modules[cle[1]] ?? cle[1],
                style: TextStyle(color: C.doux, fontSize: 13)),
            const SizedBox(height: 6),
            SegmentsSeuil(b.absences, seuilAbsences),
          ]),
        ),
        const SizedBox(width: 12),
        _badge(b),
      ]),
    );
  }

  Widget _badge(Bilan b) {
    final badge = Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: b.aSurveiller ? C.violet : C.lav,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text('${b.absences}/$seuilAbsences',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: b.aSurveiller ? Colors.white : C.violetFonce,
              fontWeight: FontWeight.w800)),
    );
    return b.aSurveiller ? Pulsation(child: badge) : badge;
  }
}

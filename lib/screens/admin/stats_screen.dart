import 'package:flutter/material.dart';

import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/widgets/vide_view.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/groupe.dart';
import 'package:presentia/models/module.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';
import 'package:presentia/services/firestore_service.dart';

/// Écran 5 : Statistiques (graphique en barres des absences par module).
/// Semaine 2 : calculées depuis Firestore (séances + absences).
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late Future<(List<Groupe>, List<Module>)> _reference;
  // Non finals : « Réessayer » recrée les flux après une erreur.
  late Stream<List<Seance>> _seances;
  late Stream<List<Absence>> _absences;
  String? _groupeId;

  /// Barre touchée dans le graphique (null : le module le plus touché).
  int? _selection;

  @override
  void initState() {
    super.initState();
    _reference = _charger();
    _seances = FirestoreService.seances();
    _absences = FirestoreService.absences();
  }

  Future<(List<Groupe>, List<Module>)> _charger() async {
    final g = FirestoreService.groupes();
    final m = FirestoreService.modules();
    return (await g, await m);
  }

  /// Absences (statut « absent ») par module, pour un groupe.
  static Map<String, int> _compter(
    List<Seance> seances,
    List<Absence> absences,
    String groupeId,
  ) {
    final moduleDeSeance = {
      for (final s in seances)
        if (s.groupeId == groupeId) s.id: s.moduleId,
    };
    final resultat = <String, int>{};
    for (final a in absences) {
      if (a.statut != StatutAbsence.absent) continue;
      final moduleId = moduleDeSeance[a.seanceId];
      if (moduleId == null) continue; // séance d'un autre groupe
      resultat[moduleId] = (resultat[moduleId] ?? 0) + 1;
    }
    return resultat;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AdminAppBar(
        title: 'Statistiques',
        subtitle: 'Absences par module',
        showBackButton: false,
        showLogout: true,
      ),
      body: SafeArea(
        child: FutureBuilder<(List<Groupe>, List<Module>)>(
          future: _reference,
          builder: (context, ref) {
            if (ref.hasError) {
              return ErreurView(
                erreur: ref.error!,
                onRetry: () => setState(() => _reference = _charger()),
              );
            }
            if (!ref.hasData) {
              return const ChargementView();
            }
            final (groupes, modules) = ref.data!;
            if (groupes.isEmpty) {
              return const VideView(
                message: 'Aucun groupe enregistré.',
                icone: Icons.groups_outlined,
              );
            }
            if (modules.isEmpty) {
              return const VideView(
                message: 'Aucun module enregistré.',
                icone: Icons.menu_book_outlined,
              );
            }
            _groupeId ??= groupes.first.id;
            return _contenu(groupes, modules);
          },
        ),
      ),
    );
  }

  Widget _contenu(List<Groupe> groupes, List<Module> modules) {
    return StreamBuilder<List<Seance>>(
      stream: _seances,
      builder: (context, snapSeances) {
        return StreamBuilder<List<Absence>>(
          stream: _absences,
          builder: (context, snapAbsences) {
            final erreur = snapSeances.hasError || snapAbsences.hasError;
            final charge = snapSeances.hasData && snapAbsences.hasData;

            Map<String, int> donnees = const {};
            if (charge) {
              donnees = _compter(
                  snapSeances.data!, snapAbsences.data!, _groupeId!);
            }
            final valeurs = [for (final m in modules) donnees[m.id] ?? 0];
            final total = valeurs.fold<int>(0, (a, b) => a + b);
            final maxValeur = valeurs.fold<int>(0, (a, b) => a > b ? a : b);
            final indexMax =
                maxValeur == 0 ? -1 : valeurs.indexOf(maxValeur);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _choixGroupe(groupes),
                const SizedBox(height: 14),
                if (erreur)
                  ErreurView(
                    erreur: (snapSeances.error ?? snapAbsences.error)!,
                    onRetry: () => setState(() {
                      _seances = FirestoreService.seances();
                      _absences = FirestoreService.absences();
                    }),
                  )
                else if (!charge)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: ChargementView(),
                  )
                else ...[
                  _chiffres(total, modules.length),
                  if (total == 0) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Aucune absence enregistrée pour ce groupe.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: C.doux),
                    ),
                  ],
                  _titre('Absences par module'),
                  _graphique(modules, valeurs, total, indexMax),
                  _titre('Classement'),
                  _vueClassement(modules, valeurs, total),
                ],
              ],
            );
          },
        );
      },
    );
  }

  /// Pastilles des groupes : un toucher suffit pour changer.
  Widget _choixGroupe(List<Groupe> groupes) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        for (final g in groupes)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () => setState(() {
                _groupeId = g.id;
                _selection = null;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  gradient: g.id == _groupeId
                      ? degradeBouton
                      : LinearGradient(colors: [C.carte, C.carte]),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: ombreCarte,
                ),
                child: Text('Groupe ${g.nom}',
                    style: TextStyle(
                        color:
                            g.id == _groupeId ? Colors.white : C.violetFonce,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _titre(String texte) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
        child: Row(children: [
          Container(
            width: 5,
            height: 18,
            decoration: BoxDecoration(
              gradient: degradeBouton,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Text(texte,
              style: TextStyle(
                  color: C.texte,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _tuile(IconData icone, String valeur, String legende) => Expanded(
        child: CarteVerre(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Halo(icone: icone),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(valeur,
                        maxLines: 1,
                        style: TextStyle(
                            color: C.violetFonce,
                            fontSize: 24,
                            fontWeight: FontWeight.w800)),
                    Text(legende,
                        maxLines: 2,
                        style: TextStyle(color: C.doux, fontSize: 11)),
                  ]),
            ),
          ]),
        ),
      );

  Widget _chiffres(int total, int nbModules) {
    final moyenne = nbModules == 0 ? 0.0 : total / nbModules;
    return Entree(
      child: Row(children: [
        _tuile(Icons.event_busy_outlined, '$total', 'absences au total'),
        const SizedBox(width: 12),
        _tuile(Icons.timeline, moyenne.toStringAsFixed(1),
            'en moyenne par module'),
      ]),
    );
  }

  /// Barres violettes animées. Toucher une barre affiche son détail.
  Widget _graphique(
      List<Module> modules, List<int> valeurs, int total, int indexMax) {
    final maxValeur = valeurs.fold<int>(0, (a, b) => a > b ? a : b);
    final choix = _selection != null && _selection! < modules.length
        ? _selection!
        : (indexMax == -1 ? 0 : indexMax);
    final part = total == 0 ? 0 : (valeurs[choix] * 100 / total).round();

    return Entree(
      rang: 1,
      child: CarteVerre(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
        child: Column(children: [
          SizedBox(
            height: 190,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_groupeId),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutBack,
              builder: (context, v, _) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < modules.length; i++)
                    Expanded(
                      child: _barre(i, valeurs[i],
                          maxValeur == 0 ? 0 : valeurs[i] / maxValeur, v,
                          i == choix),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Container(
              key: ValueKey('$_groupeId-$choix'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: C.lav,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'M${choix + 1} · ${modules[choix].nom}\n'
                '${valeurs[choix]} absence${valeurs[choix] > 1 ? 's' : ''}'
                ' · $part % du total',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: C.violetNuit,
                    height: 1.5,
                    fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _barre(
      int i, int valeur, double hauteur, double avance, bool choisie) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selection = i),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Column(children: [
          Text('$valeur',
              style: TextStyle(
                  color: choisie ? C.violetFonce : C.doux,
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Expanded(
            child: Container(
              width: 34,
              alignment: Alignment.bottomCenter,
              decoration: BoxDecoration(
                color: C.lav.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(17),
              ),
              child: FractionallySizedBox(
                widthFactor: 1,
                heightFactor: (hauteur * avance).clamp(0.0, 1.0).toDouble(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: choisie
                          ? const [Color(0xFF45179F), Color(0xFF9F67FF)]
                          : const [Color(0xFF8B5CF6), Color(0xFFD8B4FE)],
                    ),
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: choisie
                        ? [
                            BoxShadow(
                                color: C.violet.withValues(alpha: 0.55),
                                blurRadius: 14),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('M${i + 1}',
              style: TextStyle(
                  color: choisie ? C.violetFonce : C.doux,
                  fontSize: 12,
                  fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }

  /// Les modules du plus touché au moins touché.
  Widget _vueClassement(List<Module> modules, List<int> valeurs, int total) {
    final ordre = [for (var i = 0; i < modules.length; i++) i]
      ..sort((a, b) => valeurs[b].compareTo(valeurs[a]));
    return Column(
      key: const ValueKey('classement'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var rang = 0; rang < ordre.length; rang++)
          Entree(
            key: ValueKey('$_groupeId-${ordre[rang]}'),
            rang: rang,
            child: CarteVerre(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Halo(texte: '${rang + 1}'),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(modules[ordre[rang]].nom,
                          style: TextStyle(
                              color: C.texte, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Jauge(total == 0 ? 0 : valeurs[ordre[rang]] / total),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text('${valeurs[ordre[rang]]}',
                    style: TextStyle(
                        color: C.violetFonce,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
      ],
    );
  }
}

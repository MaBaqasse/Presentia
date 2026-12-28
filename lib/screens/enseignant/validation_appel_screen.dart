import 'package:flutter/material.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/seance_service.dart';

/// Argument de l'écran (décision 1 du rapport de P1). [methode] vaut
/// Methode.visage par défaut ; l'appel vocal passe Methode.vocale.
class ValidationAppelArgs {
  final String seanceId;
  final List<LigneAppelVocal> lignes;
  final int visagesNonIdentifies;
  final Methode methode;
  /// Vrai si la réponse est simulée (mode démonstration).
  final bool simule;
  const ValidationAppelArgs(this.seanceId, this.lignes,
      [this.visagesNonIdentifies = 0,
      this.methode = Methode.visage,
      this.simule = false]);
}

class ValidationAppelScreen extends StatefulWidget {
  const ValidationAppelScreen({super.key});
  @override
  State<ValidationAppelScreen> createState() => _ValidationAppelScreenState();
}

class _ValidationAppelScreenState extends State<ValidationAppelScreen> {
  ValidationAppelArgs? _args;
  Future<List<Utilisateur>>? _etudiants;
  final Map<int, StatutAbsence> _choix = {}; // choix de l'enseignant
  final Map<int, String> _affectes = {}; // ligne sans étudiant -> étudiant
  bool _envoi = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_args == null) {
      _args = AppRoutes.lireArgument<ValidationAppelArgs>(context);
      _etudiants = _charger(_args!.seanceId);
    }
  }

  Future<List<Utilisateur>> _charger(String seanceId) async {
    final s = await SeanceService.seance(seanceId);
    return s == null ? <Utilisateur>[] : SeanceService.etudiantsDuGroupe(s.groupeId);
  }

  String? _idDe(int i) {
    final Object? id = _args!.lignes[i].etudiantId;
    return id is String ? id : _affectes[i];
  }

  StatutAbsence? _decision(int i) {
    final Object? propose = _args!.lignes[i].statut;
    return _choix[i] ?? (propose is StatutAbsence ? propose : null);
  }

  // Étudiants non cités : absents en un clic, corrigeables avant de valider.
  void _marquerAutresAbsents() {
    final messager = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final lignes = _args!.lignes;
    if (List.generate(lignes.length, _idDe).contains(null)) {
      messager.showSnackBar(const SnackBar(
          content: Text("Choisissez d'abord l'étudiant des lignes non identifiées.")));
      return;
    }
    final decides = <String, StatutAbsence>{};
    for (var i = 0; i < lignes.length; i++) {
      final d = _decision(i);
      if (d != null) decides[_idDe(i)!] = d;
    }
    var marques = 0;
    setState(() {
      for (var i = 0; i < lignes.length; i++) {
        // Une ligne « à vérifier » reste à la main de l'enseignant.
        if (_decision(i) == null && lignes[i].etat.name != 'aVerifier') {
          _choix[i] = decides[_idDe(i)] ?? StatutAbsence.absent;
          marques++;
        }
      }
    });
    messager.showSnackBar(SnackBar(
        content: Text(marques == 0
            ? 'Aucune ligne à compléter.'
            : '$marques ligne(s) complétée(s).')));
  }

  Future<void> _valider() async {
    final args = _args!;
    final statuts = <String, StatutAbsence>{};
    var manquants = 0;
    for (var i = 0; i < args.lignes.length; i++) {
      final id = _idDe(i);
      final d = _decision(i);
      if (id == null || d == null) {
        manquants++;
      } else {
        statuts[id] = d;
      }
    }
    final messager = ScaffoldMessenger.of(context);
    if (manquants > 0) {
      messager.showSnackBar(SnackBar(
          content: Text('Choisissez présent ou absent pour $manquants ligne(s).')));
      return;
    }
    setState(() => _envoi = true);
    try {
      await SeanceService.enregistrerResultatIA(
          seanceId: args.seanceId, statuts: statuts, methode: args.methode);
      if (!mounted) return;
      messager.showSnackBar(const SnackBar(content: Text('Appel enregistré')));
      Navigator.popUntil(
          context, (r) => r.settings.name == AppRoutes.feuilleAppel);
    } catch (e) {
      if (!mounted) return;
      setState(() => _envoi = false);
      messager.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  Puce _puce(String etat) => switch (etat) {
        'reconnu' => const Puce('Reconnu', forte: true, icone: Icons.check),
        'aVerifier' => const Puce('À vérifier', icone: Icons.help_outline),
        'nonReconnu' => const Puce('Non reconnu', icone: Icons.close),
        'sansPhoto' => const Puce('Sans photo'),
        _ => const Puce('Non traité'),
      };

  @override
  Widget build(BuildContext context) {
    final args = _args!;
    final source = args.methode == Methode.vocale ? 'voix' : 'visages';
    return DecorP3(
        child: Scaffold(
      appBar: EnTete(
          titre: "Validation de l'appel", sousTitre: 'Source : $source'),
      body: Largeur(
        child: FutureBuilder<List<Utilisateur>>(
          future: _etudiants,
          builder: (context, snap) {
            if (snap.hasError) {
              return ErreurView(
                  erreur: snap.error!,
                  onRetry: () => setState(
                      () => _etudiants = _charger(args.seanceId)));
            }
            if (snap.connectionState != ConnectionState.done) {
              return const ChargementView();
            }
            final etudiants = snap.data!;
            final noms = {for (final e in etudiants) e.id: e};
            int nb(String etat) =>
                args.lignes.where((l) => l.etat.name == etat).length;
            return Column(children: [
              Expanded(
                child: ListView(children: [
                  if (args.simule)
                    CarteVerre(
                      child: Text(
                        'Réponse enregistrée (mode démonstration)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: C.texte, fontWeight: FontWeight.bold),
                      ),
                    ),
                  _resume(
                    nb('reconnu'),
                    nb('aVerifier'),
                    nb('nonReconnu') + nb('sansPhoto') + nb('nonTraite'),
                    args.visagesNonIdentifies,
                  ),
                  const SizedBox(height: 8),
                  if (args.lignes.isEmpty) const EtatVide('Aucun résultat'),
                  for (var i = 0; i < args.lignes.length; i++)
                    Entree(rang: i, child: _ligne(i, noms, etudiants)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: CustomButton(
                  label: 'Marquer les autres absents',
                  outlined: true,
                  onPressed: _envoi ? null : _marquerAutresAbsents,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Reflet(
                  child: CustomButton(
                    label: 'Valider et notifier',
                    isLoading: _envoi,
                    onPressed: _valider,
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    ));
  }

  Widget _resume(int reconnus, int aVerifier, int aDecider, int inconnus) {
    return Entree(
      child: CarteVerre(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: ResumeCompact(
          icone: Icons.how_to_reg_outlined,
          nombre: reconnus,
          total: reconnus + aVerifier + aDecider,
          legende: 'reconnus',
          details: [
            if (aVerifier > 0) '$aVerifier à vérifier',
            if (aDecider > 0) '$aDecider à décider',
            if (inconnus > 0) '$inconnus visages non identifiés',
          ],
        ),
      ),
    );
  }

  Widget _ligne(int i, Map<String, Utilisateur> noms, List<Utilisateur> etudiants) {
    final l = _args!.lignes[i];
    final id = _idDe(i);
    final u = id == null ? null : noms[id];
    final nom = u != null ? '${u.nom} ${u.prenom}' : (id ?? 'Non identifié');
    final Object? conf = l.confiance;
    final Object? vues = l.vues;
    final Object? nbImages = l.nbImages;
    final Object? entendu = l.entendu;
    final details = [
      if (entendu != null && '$entendu'.isNotEmpty) 'Entendu : « $entendu »',
      if (conf is num && conf > 0) '${conf.round()} %',
      if (vues is int && nbImages is int) 'vu sur $vues/$nbImages images',
    ].join(' · ');

    return CarteVerre(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Halo(texte: u != null ? '${u.prenom[0]}${u.nom[0]}' : '?'),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nom,
                  style: TextStyle(
                      color: C.texte,
                      fontSize: 15,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              _puce(l.etat.name),
              if (details.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(details,
                    style: TextStyle(
                        color: C.doux,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ],
            ]),
          ),
        ]),
        if (l.etudiantId == null)
          DropdownButton<String>(
            isExpanded: true,
            hint: const Text("Choisir l'étudiant"),
            value: _affectes[i],
            items: [
              for (final e in etudiants)
                DropdownMenuItem(
                    value: e.id, child: Text('${e.nom} ${e.prenom}')),
            ],
            onChanged: (v) => setState(() {
              if (v != null) _affectes[i] = v;
            }),
          ),
        const SizedBox(height: 12),
        SegmentGlissant<StatutAbsence>(
          plein: true,
          segments: const [
            Segment(StatutAbsence.present, 'Présent', Icons.check),
            Segment(StatutAbsence.absent, 'Absent', Icons.close),
          ],
          valeur: _decision(i),
          // Toucher à nouveau retire le choix, comme avant.
          onChanged: (statut) => setState(() {
            if (_decision(i) == statut) {
              _choix.remove(i);
            } else {
              _choix[i] = statut;
            }
          }),
        ),
      ]),
    );
  }
}

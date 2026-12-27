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
        'reconnu' => const Puce('Reconnu', forte: true),
        'aVerifier' => const Puce('À vérifier'),
        'nonReconnu' => const Puce('Non reconnu'),
        'sansPhoto' => const Puce('Sans photo'),
        _ => const Puce('Non traité'),
      };

  Widget _rond(int i, StatutAbsence statut, IconData icone, String label) {
    final choisi = _decision(i) == statut;
    final fond = choisi
        ? (statut == StatutAbsence.present ? C.violet : C.texte)
        : Colors.transparent;
    return Expanded(
      child: Semantics(
        button: true,
        selected: choisi,
        child: Material(
          color: fond,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            // Toucher à nouveau retire le choix, comme avant.
            onTap: () => setState(() {
              if (choisi) {
                _choix.remove(i);
              } else {
                _choix[i] = statut;
              }
            }),
            child: SizedBox(
              height: 44,
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icone, size: 18, color: choisi ? Colors.white : C.violet),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: choisi ? Colors.white : C.texte)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = _args!;
    final source = args.methode == Methode.vocale ? 'voix' : 'visages';
    return DecorP3(
        child: Scaffold(
      appBar: BarreP3(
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
                    const CarteVerre(
                      child: Text(
                        'Réponse enregistrée (mode démonstration)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: C.texte, fontWeight: FontWeight.bold),
                      ),
                    ),
                  AnneauResultat(
                    reconnus: nb('reconnu'),
                    aVerifier: nb('aVerifier'),
                    aDecider:
                        nb('nonReconnu') + nb('sansPhoto') + nb('nonTraite'),
                    note: args.visagesNonIdentifies > 0
                        ? '${args.visagesNonIdentifies} visages non identifiés dans la vidéo'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  if (args.lignes.isEmpty) const EtatVide('Aucun résultat'),
                  for (var i = 0; i < args.lignes.length; i++)
                    Entree(rang: i, child: _ligne(i, noms, etudiants)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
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
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nom,
                        style: const TextStyle(
                            color: C.texte,
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                    if (details.isNotEmpty)
                      Text(details,
                          style:
                              const TextStyle(color: C.doux, fontSize: 12)),
                  ]),
            ),
          ),
          const SizedBox(width: 6),
          _puce(l.etat.name),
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
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: C.violet.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(children: [
            _rond(i, StatutAbsence.present, Icons.check, 'Présent'),
            const SizedBox(width: 4),
            _rond(i, StatutAbsence.absent, Icons.close, 'Absent'),
          ]),
        ),
      ]),
    );
  }
}

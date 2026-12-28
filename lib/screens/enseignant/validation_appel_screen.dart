import 'package:flutter/material.dart';
import 'package:presentia/core/widgets/decor.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/status_chip.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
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
    final lignes = _args!.lignes;
    if (List.generate(lignes.length, _idDe).contains(null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Choisissez d'abord l'étudiant des lignes non identifiées.")));
      return;
    }
    final decides = <String, StatutAbsence>{};
    for (var i = 0; i < lignes.length; i++) {
      final d = _decision(i);
      if (d != null) decides[_idDe(i)!] = d;
    }
    setState(() {
      for (var i = 0; i < lignes.length; i++) {
        // Une ligne « à vérifier » reste à la main de l'enseignant.
        if (_decision(i) == null && lignes[i].etat.name != 'aVerifier') {
          _choix[i] = decides[_idDe(i)] ?? StatutAbsence.absent;
        }
      }
    });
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

  StatusChip _puce(String etat) => switch (etat) {
        'reconnu' =>
          const StatusChip(type: StatusType.present, label: 'Reconnu'),
        'aVerifier' =>
          const StatusChip(type: StatusType.pending, label: 'À vérifier'),
        'nonReconnu' =>
          const StatusChip(type: StatusType.neutral, label: 'Non reconnu'),
        'sansPhoto' =>
          const StatusChip(type: StatusType.neutral, label: 'Sans photo'),
        _ => const StatusChip(type: StatusType.neutral, label: 'Non traité'),
      };

  @override
  Widget build(BuildContext context) {
    final args = _args!;
    final source = args.methode == Methode.vocale ? 'voix' : 'visages';
    return Scaffold(
      appBar: EnseignantAppBar(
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
              if (args.simule)
                Container(
                  width: double.infinity,
                  color: AppColors.pending.withValues(alpha: 0.12),
                  padding: const EdgeInsets.all(10),
                  child: const Text(
                    'Réponse enregistrée (mode démonstration)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.pending, fontWeight: FontWeight.bold),
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                            begin: 0,
                            end: args.lignes.isEmpty
                                ? 0
                                : nb('reconnu') / args.lignes.length),
                        duration: const Duration(milliseconds: 1200),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => CircularProgressIndicator(
                          value: v,
                          strokeWidth: 9,
                          strokeCap: StrokeCap.round,
                          backgroundColor: const Color(0xFFEDE9FE),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Text(
                        '${nb('reconnu')} reconnus\n'
                        '${nb('aVerifier')} à vérifier\n'
                        '${nb('nonReconnu') + nb('sansPhoto') + nb('nonTraite')} à décider',
                        style: styleTitre.copyWith(height: 1.6),
                      ),
                    ),
                  ]),
                ),
              ),
              if (args.visagesNonIdentifies > 0)
                Text('${args.visagesNonIdentifies} visages non identifiés dans la vidéo',
                    style: const TextStyle(color: AppColors.neutral)),
              Expanded(
                child: ListView(children: [
                  if (args.lignes.isEmpty) const EtatVide('Aucun résultat'),
                  for (var i = 0; i < args.lignes.length; i++)
                    _ligne(i, noms, etudiants),
                ]),
              ),
              TextButton(
                onPressed: _envoi ? null : _marquerAutresAbsents,
                child: const Text('Marquer les autres absents'),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: CustomButton(
                  label: 'Valider et notifier',
                  isLoading: _envoi,
                  onPressed: _valider,
                ),
              ),
            ]);
          },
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
    final decision = _decision(i);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, gradient: degradeViolet),
              child: Text(u != null ? '${u.prenom[0]}${u.nom[0]}' : '?',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nom, style: styleTitre),
                    if (details.isNotEmpty)
                      Text(details,
                          style: const TextStyle(color: AppColors.neutral)),
                  ]),
            ),
            _puce(l.etat.name),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            if (l.etudiantId == null)
              Expanded(
                child: DropdownButton<String>(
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
              )
            else
              const Spacer(),
            SegmentedButton<StatutAbsence>(
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: AppColors.primary,
                selectedForegroundColor: Colors.white,
              ),
              segments: const [
                ButtonSegment(
                    value: StatutAbsence.present, label: Text('Présent')),
                ButtonSegment(
                    value: StatutAbsence.absent, label: Text('Absent')),
              ],
              selected: {if (decision != null) decision},
              onSelectionChanged: (v) => setState(() {
                if (v.isEmpty) {
                  _choix.remove(i);
                } else {
                  _choix[i] = v.first;
                }
              }),
            ),
          ]),
        ]),
      ),
    );
  }
}
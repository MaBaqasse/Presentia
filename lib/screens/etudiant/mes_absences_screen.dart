import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/logout_button.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/seance_service.dart';

String _jour(DateTime d) => '${'${d.day}'.padLeft(2, '0')}/'
    '${'${d.month}'.padLeft(2, '0')}/${d.year}';

class MesAbsencesScreen extends StatefulWidget {
  const MesAbsencesScreen({super.key});
  @override
  State<MesAbsencesScreen> createState() => _MesAbsencesScreenState();
}

class _MesAbsencesScreenState extends State<MesAbsencesScreen> {
  Stream<List<Absence>>? _absences;
  Stream<List<Reclamation>>? _reclamations;
  Stream<List<NotificationApp>>? _notifications;
  String _filtre = ''; // '' = tous les modules
  final Map<String, String> _moduleDe = {}; // id de séance -> module
  final Set<String> _demandes = {};

  void _chargerModule(String seanceId) {
    if (!_demandes.add(seanceId)) return;
    SeanceService.contexteSeance(seanceId).then<void>((c) {
      if (mounted) setState(() => _moduleDe[seanceId] = c.module);
    }).catchError((_) {
      _demandes.remove(seanceId);
    });
  }

  Widget _puceModule(String valeur, String label, String filtre) {
    final choisi = filtre == valeur;
    return ChoiceChip(
      label: Text(label),
      selected: choisi,
      showCheckmark: false,
      selectedColor: C.violet,
      backgroundColor: C.verre,
      side: const BorderSide(color: C.trait),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      labelStyle: TextStyle(
          color: choisi ? Colors.white : C.texte,
          fontWeight: FontWeight.bold),
      onSelected: (_) => setState(() => _filtre = valeur),
    );
  }

  Widget _choixModule(List<String> modules) {
    final filtre = modules.contains(_filtre) ? _filtre : '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(spacing: 8, children: [
        _puceModule('', 'Tous', filtre),
        for (final m in modules) _puceModule(m, m, filtre),
      ]),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_absences == null) _ecouter();
  }

  void _ecouter() {
    final id = context.read<AuthService>().utilisateur?.id ?? '';
    _absences = SeanceService.absencesDeEtudiant(id);
    _reclamations = SeanceService.reclamationsDeEtudiant(id);
    _notifications = SeanceService.notificationsDeEtudiant(id);
  }

  void _recharger() => setState(_ecouter);

  Widget _bandeau() => StreamBuilder<List<NotificationApp>>(
        stream: _notifications,
        builder: (context, snap) {
          final nonLues = (snap.data ?? []).where((n) => !n.lue).toList();
          if (nonLues.isEmpty) return const SizedBox.shrink();
          final n = nonLues.first;
          return CarteVerre(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Halo(icone: Icons.notifications_active),
              title: Text(n.message),
              subtitle: nonLues.length > 1
                  ? Text('+ ${nonLues.length - 1} autre(s) notification(s)')
                  : null,
              trailing: IconButton(
                tooltip: 'Marquer comme lue',
                icon: const Icon(Icons.close),
                onPressed: () => SeanceService.marquerNotificationLue(n.id),
              ),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    return DecorP3(
        child: Scaffold(
      appBar: const BarreP3(
          titre: 'Mes absences', retour: false, actions: [LogoutButton()]),
      body: Largeur(
        child: StreamBuilder<List<Absence>>(
          key: ObjectKey(_absences),
          stream: _absences,
          builder: (context, a) {
            if (a.hasError) {
              return ErreurView(erreur: a.error!, onRetry: _recharger);
            }
            if (!a.hasData) {
              return const ChargementView();
            }
            return StreamBuilder<List<Reclamation>>(
              stream: _reclamations,
              builder: (context, r) {
                if (r.hasError) {
                  return ErreurView(erreur: r.error!, onRetry: _recharger);
                }
                final recl = {for (final x in r.data ?? <Reclamation>[]) x.id: x};
                final liste = a.data!
                    .where((x) => x.statut != StatutAbsence.present)
                    .toList();
                for (final x in liste) {
                  _chargerModule(x.seanceId);
                }
                final modules = {
                  for (final x in liste)
                    if ((_moduleDe[x.seanceId] ?? '').isNotEmpty)
                      _moduleDe[x.seanceId]!
                }.toList()
                  ..sort();
                final filtre = modules.contains(_filtre) ? _filtre : '';
                final visibles = liste
                    .where((x) =>
                        filtre.isEmpty || _moduleDe[x.seanceId] == filtre)
                    .toList();
                return ListView(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  children: [
                    _bandeau(),
                    if (modules.isNotEmpty) _choixModule(modules),
                    if (liste.isEmpty) const EtatVide('Aucune absence'),
                    for (var i = 0; i < visibles.length; i++)
                      Entree(
                        key: ValueKey(visibles[i].id),
                        rang: i,
                        child: _CarteAbsence(
                            absence: visibles[i],
                            reclamation: recl[visibles[i].id]),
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
}

class _CarteAbsence extends StatefulWidget {
  const _CarteAbsence({required this.absence, this.reclamation});
  final Absence absence;
  final Reclamation? reclamation;
  @override
  State<_CarteAbsence> createState() => _CarteAbsenceState();
}

class _CarteAbsenceState extends State<_CarteAbsence> {
  late final Future<ContexteReclamation> _ctx =
      SeanceService.contexteSeance(widget.absence.seanceId);

  @override
  Widget build(BuildContext context) {
    final a = widget.absence;
    final rec = widget.reclamation;
    final Object? reponse = rec?.reponse;

    final Puce puce;
    var peutReclamer = false;
    if (a.statut == StatutAbsence.annulee) {
      puce = const Puce('Absence annulée');
    } else if (rec == null) {
      puce = const Puce('Absent', forte: true);
      peutReclamer = true;
    } else {
      puce = switch (rec.statut) {
        StatutReclamation.enAttente => const Puce('En attente'),
        StatutReclamation.acceptee => const Puce('Acceptée'),
        StatutReclamation.refusee => const Puce('Refusée', forte: true),
      };
    }

    return CarteVerre(
      padding: const EdgeInsets.all(16),
      child: FutureBuilder<ContexteReclamation>(
          future: _ctx,
          builder: (context, snap) {
            final c = snap.data;
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Halo(icone: Icons.event_busy),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c?.module ?? '…',
                                style: const TextStyle(
                                    color: C.texte,
                                    fontWeight: FontWeight.bold)),
                            if (c?.date != null)
                              Text(_jour(c!.date!),
                                  style: const TextStyle(color: C.doux)),
                          ]),
                    ),
                    puce,
                  ]),
                  if (reponse != null && '$reponse'.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Réponse : $reponse',
                        style: const TextStyle(color: C.doux)),
                  ],
                  if (peutReclamer) ...[
                    const SizedBox(height: 12),
                    CustomButton(
                      label: 'Réclamer',
                      outlined: true,
                      onPressed: () => Navigator.pushNamed(
                          context, AppRoutes.reclamationForm,
                          arguments: a.id),
                    ),
                  ],
                ]);
          },
        ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/app_bar_custom.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/status_chip.dart';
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

  Widget _choixModule(List<String> modules) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: DropdownButton<String>(
          isExpanded: true,
          value: modules.contains(_filtre) ? _filtre : '',
          items: [
            const DropdownMenuItem(value: '', child: Text('Module : tous')),
            for (final m in modules)
              DropdownMenuItem(value: m, child: Text('Module : $m')),
          ],
          onChanged: (v) => setState(() => _filtre = v ?? ''),
        ),
      );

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
          return Card(
            color: AppColors.primary.withValues(alpha: 0.1),
            child: ListTile(
              leading:
                  const Icon(Icons.notifications_active, color: AppColors.primary),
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
    return Scaffold(
      appBar: const AppBarCustom(
          title: 'Mes absences', showBackButton: false, showLogout: true),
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
                    for (final x in visibles)
                      _entree(
                          ValueKey('a_${x.id}'),
                          _CarteAbsence(
                              key: ValueKey(x.id),
                              absence: x,
                              reclamation: recl[x.id])),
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

class _CarteAbsence extends StatefulWidget {
  const _CarteAbsence({super.key, required this.absence, this.reclamation});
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

    final StatusChip puce;
    var peutReclamer = false;
    if (a.statut == StatutAbsence.annulee) {
      puce = const StatusChip(type: StatusType.present, label: 'Absence annulée');
    } else if (rec == null) {
      puce = const StatusChip(type: StatusType.absent, label: 'Absent');
      peutReclamer = true;
    } else {
      puce = switch (rec.statut) {
        StatutReclamation.enAttente =>
          const StatusChip(type: StatusType.pending, label: 'En attente'),
        StatutReclamation.acceptee =>
          const StatusChip(type: StatusType.present, label: 'Acceptée'),
        StatutReclamation.refusee =>
          const StatusChip(type: StatusType.absent, label: 'Refusée'),
      };
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: FutureBuilder<ContexteReclamation>(
          future: _ctx,
          builder: (context, snap) {
            final c = snap.data;
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.event_busy_outlined,
                          color: Color(0xFF7C3AED)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c?.module ?? '…', style: styleTitre),
                            if (c?.date != null) Text(_jour(c!.date!)),
                          ]),
                    ),
                    puce,
                  ]),
                  if (reponse != null && '$reponse'.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Réponse : $reponse',
                        style: const TextStyle(color: AppColors.neutral)),
                  ],
                  if (peutReclamer) ...[
                    const SizedBox(height: 12),
                    CustomButton(
                      label: 'Réclamer  ›',
                      onPressed: () => Navigator.pushNamed(
                          context, AppRoutes.reclamationForm,
                          arguments: a.id),
                    ),
                  ],
                ]);
          },
        ),
      ),
    );
  }
}

/// Apparition en glissant vers le haut.
Widget _entree(Key cle, Widget enfant) => TweenAnimationBuilder<double>(
      key: cle,
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child:
            Transform.translate(offset: Offset(0, 30 * (1 - v)), child: child),
      ),
      child: enfant,
    );

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/widgets/carte_compte.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/seance_service.dart';
import 'package:presentia/services/suivi_service.dart';
import 'package:presentia/screens/etudiant/carte_suivi.dart';

String _jour(DateTime d) => '${'${d.day}'.padLeft(2, '0')}/'
    '${'${d.month}'.padLeft(2, '0')}/${d.year}';

/// Espace étudiant : présence, absences, notifications et compte.
class MesAbsencesScreen extends StatefulWidget {
  const MesAbsencesScreen({super.key});
  @override
  State<MesAbsencesScreen> createState() => _MesAbsencesScreenState();
}

class _MesAbsencesScreenState extends State<MesAbsencesScreen> {
  Stream<List<Absence>>? _absences;
  Stream<List<Reclamation>>? _reclamations;
  Stream<List<NotificationApp>>? _notifications;
  int _onglet = 0; // 0 = présence, 1 = absences, 2 = notifications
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
      backgroundColor: C.carte,
      side: BorderSide(color: C.trait),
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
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

  @override
  Widget build(BuildContext context) {
    final prenom =
        context.read<AuthService>().utilisateur?.prenom.trim() ?? '';
    final heure = DateTime.now().hour;
    final salut = heure >= 5 && heure < 18 ? 'Bonjour' : 'Bonsoir';

    return PopScope(
      canPop: _onglet == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _onglet = 0);
      },
      child: StreamBuilder<List<NotificationApp>>(
        key: ObjectKey(_notifications),
        stream: _notifications,
        builder: (context, snap) {
          final notifications = snap.data ?? const <NotificationApp>[];
          final nonLues = notifications.where((n) => !n.lue).length;
          return DecorP3(
            child: Scaffold(
              appBar: EnTete(
                titre: switch (_onglet) {
                  0 => prenom.isEmpty ? salut : '$salut, $prenom',
                  1 => 'Mes absences',
                  _ => 'Notifications',
                },
                sousTitre: nonLues == 0
                    ? 'Tout est à jour'
                    : '$nonLues notification${nonLues > 1 ? 's' : ''} '
                        'non lue${nonLues > 1 ? 's' : ''}',
                avant: _onglet == 0 ? const Coucou() : null,
                retour: false,
              ),
              body: _corps(snap, notifications),
              bottomNavigationBar: BarreNav(
                index: _onglet,
                onChanged: (i) {
                  if (i == 3) {
                    montrerCompte(context);
                  } else {
                    setState(() => _onglet = i);
                  }
                },
                onglets: [
                  const Onglet(Icons.home_outlined, 'Ma présence'),
                  const Onglet(Icons.event_busy_outlined, 'Mes absences'),
                  Onglet(Icons.notifications_none, 'Notifications',
                      badge: nonLues),
                  const Onglet(Icons.person_outline, 'Mon compte'),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _pageNotifications(AsyncSnapshot<List<NotificationApp>> snap,
      List<NotificationApp> notifications) {
    if (snap.hasError) {
      return ErreurView(erreur: snap.error!, onRetry: _recharger);
    }
    if (!snap.hasData) return const ChargementView();
    if (notifications.isEmpty) {
      return const EtatVide('Aucune notification');
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        for (var i = 0; i < notifications.length; i++)
          Entree(
            key: ValueKey(notifications[i].id),
            rang: i,
            child: _notification(notifications[i]),
          ),
      ],
    );
  }

  Widget _notification(NotificationApp n) => CarteVerre(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(children: [
          Halo(
              icone: n.lue
                  ? Icons.notifications_none
                  : Icons.notifications_active_outlined),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.message,
                  style: TextStyle(
                      color: n.lue ? C.doux : C.texte,
                      fontWeight: n.lue ? FontWeight.w500 : FontWeight.w800)),
              const SizedBox(height: 4),
              Text(_jour(n.date),
                  style: TextStyle(color: C.doux, fontSize: 12)),
            ]),
          ),
          if (!n.lue)
            IconButton(
              tooltip: 'Marquer comme lue',
              icon: Icon(Icons.done_all, color: C.violetFonce),
              onPressed: () => SeanceService.marquerNotificationLue(n.id),
            ),
        ]),
      );

  /// Les flux restent ouverts quand on change d'onglet ; seule la page
  /// affichée change, avec sa transition.
  Widget _corps(AsyncSnapshot<List<NotificationApp>> snap,
          List<NotificationApp> notifications) =>
      StreamBuilder<List<Absence>>(
        key: ObjectKey(_absences),
        stream: _absences,
        builder: (context, a) => StreamBuilder<List<Reclamation>>(
          stream: _reclamations,
          builder: (context, r) {
            final Widget page;
            if (_onglet == 2) {
              page = _pageNotifications(snap, notifications);
            } else if (a.hasError || r.hasError) {
              page = ErreurView(
                  erreur: (a.error ?? r.error)!, onRetry: _recharger);
            } else if (!a.hasData) {
              page = const ChargementView();
            } else {
              // Les présences comptent aussi pour le taux.
              for (final x in a.data!) {
                _chargerModule(x.seanceId);
              }
              page = _onglet == 0
                  ? _pagePresence(a.data!)
                  : _pageAbsences(a.data!, r.data ?? const <Reclamation>[]);
            }
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (enfant, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                          begin: const Offset(0.08, 0), end: Offset.zero)
                      .animate(animation),
                  child: enfant,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(_onglet),
                child: Largeur(child: page),
              ),
            );
          },
        ),
      );

  Widget _pagePresence(List<Absence> lignes) {
    final bilans = bilansParModule(lignes, _moduleDe);
    if (bilans.isEmpty) return const EtatVide('Aucun appel enregistré');
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        Entree(child: ResumePresence(bilans)),
        ListeModules(bilans),
      ],
    );
  }

  Widget _pageAbsences(
      List<Absence> lignes, List<Reclamation> reclamations) {
    final recl = {for (final x in reclamations) x.id: x};
    final liste =
        lignes.where((x) => x.statut != StatutAbsence.present).toList();
    final modules = {
      for (final x in liste)
        if ((_moduleDe[x.seanceId] ?? '').isNotEmpty) _moduleDe[x.seanceId]!
    }.toList()
      ..sort();
    final filtre = modules.contains(_filtre) ? _filtre : '';
    final visibles = liste
        .where((x) => filtre.isEmpty || _moduleDe[x.seanceId] == filtre)
        .toList();
    final absences =
        visibles.where((x) => x.statut == StatutAbsence.absent).length;
    final attente = visibles
        .where((x) => recl[x.id]?.statut == StatutReclamation.enAttente)
        .length;
    final acceptees = visibles
        .where((x) => recl[x.id]?.statut == StatutReclamation.acceptee)
        .length;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        if (liste.isNotEmpty)
          Entree(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: Row(children: [
                Expanded(child: CaseNombre('$absences', 'absences')),
                const SizedBox(width: 8),
                Expanded(child: CaseNombre('$attente', 'en attente')),
                const SizedBox(width: 8),
                Expanded(child: CaseNombre('$acceptees', 'acceptées')),
              ]),
            ),
          ),
        if (modules.isNotEmpty) _choixModule(modules),
        if (liste.isEmpty) const EtatVide('Aucune absence'),
        for (var i = 0; i < visibles.length; i++)
          Entree(
            key: ValueKey(visibles[i].id),
            rang: i + 1,
            child: _CarteAbsence(
                absence: visibles[i], reclamation: recl[visibles[i].id]),
          ),
      ],
    );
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
      puce = const Puce('Absent', forte: true, icone: Icons.close);
      peutReclamer = true;
    } else {
      puce = switch (rec.statut) {
        StatutReclamation.enAttente =>
          const Puce('En attente', icone: Icons.schedule),
        StatutReclamation.acceptee =>
          const Puce('Acceptée', icone: Icons.check),
        StatutReclamation.refusee => const Puce('Refusée', forte: true),
      };
    }

    return CarteVerre(
      padding: const EdgeInsets.all(14),
      child: FutureBuilder<ContexteReclamation>(
        future: _ctx,
        builder: (context, snap) {
          final c = snap.data;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Halo(icone: Icons.event_busy_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c?.module ?? '…',
                              style: TextStyle(
                                  color: C.texte,
                                  fontWeight: FontWeight.w800)),
                          if (c?.date != null)
                            Text(_jour(c!.date!),
                                style: TextStyle(color: C.doux)),
                          const SizedBox(height: 6),
                          puce,
                        ]),
                  ),
                  if (peutReclamer) ...[
                    const SizedBox(width: 8),
                    CustomButton(
                      label: 'Réclamer',
                      fullWidth: false,
                      onPressed: () => Navigator.pushNamed(
                          context, AppRoutes.reclamationForm,
                          arguments: a.id),
                    ),
                  ],
                ]),
                if (reponse != null && '$reponse'.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Réponse : $reponse', style: TextStyle(color: C.doux)),
                ],
              ]);
        },
      ),
    );
  }
}

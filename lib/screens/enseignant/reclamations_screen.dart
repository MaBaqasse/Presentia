import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/screens/enseignant/seances_screen.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/seance_service.dart';

class ReclamationsScreen extends StatefulWidget {
  const ReclamationsScreen({super.key});
  @override
  State<ReclamationsScreen> createState() => _ReclamationsScreenState();
}

class _ReclamationsScreenState extends State<ReclamationsScreen> {
  Stream<List<Reclamation>>? _flux;
  bool _traitees = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = context.read<AuthService>().utilisateur?.id ?? '';
    _flux ??= SeanceService.reclamationsDeEnseignant(id);
  }

  void _recharger() => setState(() {
        final id = context.read<AuthService>().utilisateur?.id ?? '';
        _flux = SeanceService.reclamationsDeEnseignant(id);
      });

  Future<void> _traiter(
      Reclamation r, StatutReclamation statut, String reponse) async {
    final action =
        statut == StatutReclamation.acceptee ? 'Accepter' : 'Refuser';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('$action la réclamation ?'),
        content: const Text('Confirmez votre décision.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messager = ScaffoldMessenger.of(context);
    try {
      await SeanceService.traiterReclamation(r, statut, reponse);
      messager.showSnackBar(SnackBar(
          content: Text(statut == StatutReclamation.acceptee
              ? 'Réclamation acceptée'
              : 'Réclamation refusée')));
    } catch (e) {
      messager.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DecorP3(
        child: Scaffold(
      appBar: const EnTete(
        titre: 'Réclamations reçues',
        sousTitre: 'Demandes des étudiants',
      ),
      body: Largeur(
        child: StreamBuilder<List<Reclamation>>(
          key: ObjectKey(_flux),
          stream: _flux,
          builder: (context, snap) {
            if (snap.hasError) {
              return ErreurView(erreur: snap.error!, onRetry: _recharger);
            }
            if (!snap.hasData) {
              return const ChargementView();
            }
            final liste = snap.data!;
            final attente = liste
                .where((r) => r.statut == StatutReclamation.enAttente)
                .toList();
            final traitees = liste
                .where((r) => r.statut != StatutReclamation.enAttente)
                .toList();
            final visibles = _traitees ? traitees : attente;
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                child: SegmentGlissant<bool>(
                  segments: [
                    Segment(false, 'En attente (${attente.length})'),
                    Segment(true, 'Traitées (${traitees.length})'),
                  ],
                  valeur: _traitees,
                  onChanged: (v) => setState(() => _traitees = v),
                ),
              ),
              Expanded(
                child: ListView(children: [
                  if (visibles.isEmpty) const EtatVide('Aucune réclamation'),
                  for (var i = 0; i < visibles.length; i++)
                    Entree(
                      key: ValueKey(visibles[i].id),
                      rang: i,
                      child: _Carte(r: visibles[i], onTraiter: _traiter),
                    ),
                ]),
              ),
            ]);
          },
        ),
      ),
    ));
  }
}

class _Carte extends StatefulWidget {
  const _Carte({required this.r, required this.onTraiter});
  final Reclamation r;
  final Future<void> Function(Reclamation, StatutReclamation, String)
      onTraiter;
  @override
  State<_Carte> createState() => _CarteState();
}

class _CarteState extends State<_Carte> {
  final _reponse = TextEditingController();
  late final Future<ContexteReclamation> _contexte =
      SeanceService.contexteReclamation(widget.r);

  @override
  void dispose() {
    _reponse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    final Object? justificatif = r.justificatif;
    final Object? reponse = r.reponse;

    return CarteVerre(
      padding: const EdgeInsets.all(16),
      child: FutureBuilder<ContexteReclamation>(
          future: _contexte,
          builder: (context, snap) {
            final ctx = snap.data;
            final nom = ctx?.etudiant ?? '…';
            final initiales = nom
                .split(' ')
                .where((m) => m.isNotEmpty)
                .take(2)
                .map((m) => m[0])
                .join();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Halo(texte: initiales),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nom,
                              style: TextStyle(
                                  color: C.texte,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          switch (r.statut) {
                            StatutReclamation.enAttente => const Puce(
                                'En attente',
                                icone: Icons.schedule),
                            StatutReclamation.acceptee => const Puce('Acceptée',
                                forte: true, icone: Icons.check),
                            StatutReclamation.refusee =>
                              const Puce('Refusée', icone: Icons.close),
                          },
                        ]),
                  ),
                ]),
                if (ctx != null) ...[
                  const SizedBox(height: 12),
                  Text(
                      '${ctx.module}'
                      '${ctx.date != null ? ' · ${formaterDate(ctx.date!)}' : ''}',
                      style: TextStyle(
                          color: C.doux, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 8),
                Text('Motif : ${r.motif}'),
                if (justificatif != null && '$justificatif'.isNotEmpty)
                  Text('Justificatif : $justificatif'),
                if (r.statut == StatutReclamation.enAttente) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _reponse,
                    decoration: const InputDecoration(
                        labelText: 'Réponse (facultative)'),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: CustomButton(
                        label: 'Accepter',
                        icon: Icons.check,
                        onPressed: () => widget.onTraiter(r,
                            StatutReclamation.acceptee, _reponse.text.trim()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomButton(
                        label: 'Refuser',
                        icon: Icons.close,
                        outlined: true,
                        onPressed: () => widget.onTraiter(r,
                            StatutReclamation.refusee, _reponse.text.trim()),
                      ),
                    ),
                  ]),
                ] else if (reponse != null && '$reponse'.isNotEmpty)
                  Text('Réponse : $reponse'),
              ],
            );
          },
        ),
    );
  }
}
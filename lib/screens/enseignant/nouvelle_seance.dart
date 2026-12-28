import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/affectation.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/services/ajout_seance_service.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/services/seance_service.dart';

/// Ouvre la fenêtre « Nouvelle séance ». La liste des séances se met à jour
/// toute seule (elle écoute Firestore).
Future<void> ouvrirNouvelleSeance(BuildContext context) async {
  final enseignantId = context.read<AuthService>().utilisateur?.id ?? '';
  final messager = ScaffoldMessenger.of(context);
  final ajoutee = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _NouvelleSeance(enseignantId: enseignantId),
  );
  if (ajoutee == true) {
    messager.showSnackBar(const SnackBar(content: Text('Séance ajoutée')));
  }
}

class _NouvelleSeance extends StatefulWidget {
  const _NouvelleSeance({required this.enseignantId});
  final String enseignantId;
  @override
  State<_NouvelleSeance> createState() => _NouvelleSeanceState();
}

class _NouvelleSeanceState extends State<_NouvelleSeance> {
  late Future<_Choix> _choix = _charger();
  Affectation? _affectation;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _debut = const TimeOfDay(hour: 8, minute: 30);
  TimeOfDay _fin = const TimeOfDay(hour: 10, minute: 30);
  bool _envoi = false;
  String? _erreur;

  Future<_Choix> _charger() async {
    final affectations =
        await AjoutSeanceService.affectationsDe(widget.enseignantId);
    final modules = await SeanceService.noms('modules');
    final groupes = await SeanceService.noms('groupes');
    return _Choix(affectations, modules, groupes);
  }

  String _heure(TimeOfDay t) =>
      '${'${t.hour}'.padLeft(2, '0')}:${'${t.minute}'.padLeft(2, '0')}';

  String _jour(DateTime d) => '${'${d.day}'.padLeft(2, '0')}/'
      '${'${d.month}'.padLeft(2, '0')}/${d.year}';

  Future<void> _choisirDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 1),
      lastDate: DateTime(_date.year + 2),
      helpText: 'Date de la séance',
      cancelText: 'Annuler',
      confirmText: 'OK',
    );
    if (d != null && mounted) setState(() => _date = d);
  }

  Future<void> _choisirHeure({required bool debut}) async {
    final t = await showTimePicker(
      context: context,
      initialTime: debut ? _debut : _fin,
      helpText: debut ? 'Heure de début' : 'Heure de fin',
      cancelText: 'Annuler',
      confirmText: 'OK',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null || !mounted) return;
    setState(() => debut ? _debut = t : _fin = t);
  }

  Future<void> _enregistrer() async {
    final a = _affectation;
    if (a == null) {
      setState(() => _erreur = 'Choisissez un module et un groupe.');
      return;
    }
    if (_fin.hour * 60 + _fin.minute <= _debut.hour * 60 + _debut.minute) {
      setState(() => _erreur = "L'heure de fin doit être après le début.");
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await AjoutSeanceService.ajouter(Seance(
        id: '',
        moduleId: a.moduleId,
        groupeId: a.groupeId,
        enseignantId: widget.enseignantId,
        date: _date,
        heureDebut: _heure(_debut),
        heureFin: _heure(_fin),
      ));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _envoi = false;
        _erreur = messageErreur(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: FutureBuilder<_Choix>(
        future: _choix,
        builder: (context, snap) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Nouvelle séance', style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),
              ..._contenu(snap, theme),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _contenu(AsyncSnapshot<_Choix> snap, ThemeData theme) {
    if (snap.hasError) {
      return [
        Text(messageErreur(snap.error!)),
        const SizedBox(height: 12),
        CustomButton(
          label: 'Réessayer',
          onPressed: () => setState(() {
            _choix = _charger();
          }),
        ),
      ];
    }
    final c = snap.data;
    if (c == null) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (c.affectations.isEmpty) {
      return const [
        Text("Aucun module ne vous est affecté. Demandez à l'administrateur."),
      ];
    }
    return [
      InputDecorator(
        decoration: const InputDecoration(labelText: 'Module et groupe'),
        isEmpty: _affectation == null,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<Affectation>(
            isExpanded: true,
            isDense: true,
            value: _affectation,
            items: [
              for (final a in c.affectations)
                DropdownMenuItem(
                  value: a,
                  child: Text(
                    '${c.modules[a.moduleId] ?? a.moduleId} – '
                    '${c.groupes[a.groupeId] ?? a.groupeId}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _envoi ? null : (a) => setState(() => _affectation = a),
          ),
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _envoi ? null : _choisirDate,
        icon: const Icon(Icons.calendar_today, size: 18),
        label: Text(_jour(_date)),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _envoi ? null : () => _choisirHeure(debut: true),
            icon: const Icon(Icons.schedule, size: 18),
            label: Text('Début ${_heure(_debut)}'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _envoi ? null : () => _choisirHeure(debut: false),
            icon: const Icon(Icons.schedule, size: 18),
            label: Text('Fin ${_heure(_fin)}'),
          ),
        ),
      ]),
      if (_erreur != null) ...[
        const SizedBox(height: 12),
        Text(_erreur!, style: TextStyle(color: theme.colorScheme.primary)),
      ],
      const SizedBox(height: 16),
      CustomButton(
        label: 'Enregistrer',
        isLoading: _envoi,
        onPressed: _enregistrer,
      ),
    ];
  }
}

class _Choix {
  const _Choix(this.affectations, this.modules, this.groupes);
  final List<Affectation> affectations;
  final Map<String, String> modules;
  final Map<String, String> groupes;
}

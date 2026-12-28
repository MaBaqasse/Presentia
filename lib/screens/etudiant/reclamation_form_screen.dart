import 'package:flutter/material.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/app_bar_custom.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/custom_text_field.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/services/seance_service.dart';

class _Cible {
  final Absence? absence;
  final ContexteReclamation contexte;
  _Cible(this.absence, this.contexte);
}

class ReclamationFormScreen extends StatefulWidget {
  const ReclamationFormScreen({super.key});
  @override
  State<ReclamationFormScreen> createState() => _ReclamationFormScreenState();
}

class _ReclamationFormScreenState extends State<ReclamationFormScreen> {
  final _cle = GlobalKey<FormState>();
  final _motif = TextEditingController();
  final _justificatif = TextEditingController();
  Future<_Cible>? _cible;
  bool _envoi = false;

  @override
  void dispose() {
    _motif.dispose();
    _justificatif.dispose();
    super.dispose();
  }

  Future<_Cible> _charger(String absenceId) async {
    final a = await SeanceService.absence(absenceId);
    final c = a == null
        ? const ContexteReclamation('', '', null)
        : await SeanceService.contexteSeance(a.seanceId);
    return _Cible(a, c);
  }

  Future<void> _envoyer(Absence a) async {
    if (!_cle.currentState!.validate()) return;
    setState(() => _envoi = true);
    final messager = ScaffoldMessenger.of(context);
    final navigateur = Navigator.of(context);
    try {
      await SeanceService.deposerReclamation(Reclamation(
        id: a.id,
        seanceId: a.seanceId,
        etudiantId: a.etudiantId,
        motif: _motif.text.trim(),
        justificatif: _justificatif.text.trim(),
        date: DateTime.now(),
      ));
      messager.showSnackBar(const SnackBar(content: Text('Réclamation envoyée')));
      navigateur.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _envoi = false);
      messager.showSnackBar(SnackBar(
          // Le service lève une Exception avec un message déjà en français.
          content: Text('$e'.startsWith('Exception: ')
              ? '$e'.substring('Exception: '.length)
              : messageErreur(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    _cible ??= _charger(AppRoutes.lireArgument<String>(context));
    return Scaffold(
      appBar: const AppBarCustom(title: 'Nouvelle réclamation'),
      body: Largeur(
        child: FutureBuilder<_Cible>(
          future: _cible,
          builder: (context, snap) {
            if (snap.hasError) {
              return ErreurView(
                  erreur: snap.error!,
                  onRetry: () => setState(() => _cible = null));
            }
            if (snap.connectionState != ConnectionState.done) {
              return const ChargementView();
            }
            final a = snap.data!.absence;
            if (a == null) return const EtatVide('Absence introuvable');
            final c = snap.data!.contexte;
            return Form(
              key: _cle,
              child: ListView(padding: const EdgeInsets.all(20), children: [
                const Center(
                  child: CircleAvatar(
                    radius: 36,
                    backgroundColor: Color(0xFFEDE9FE),
                    child: Icon(Icons.edit_note,
                        size: 38, color: Color(0xFF7C3AED)),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                    textAlign: TextAlign.center,
                    '${c.module}${c.date == null ? '' : ' · ${c.date!.day.toString().padLeft(2, '0')}/${c.date!.month.toString().padLeft(2, '0')}/${c.date!.year}'}',
                    style: styleTitre),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Motif',
                  hint: 'Décrivez le motif ici',
                  controller: _motif,
                  maxLines: 4,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Le motif est obligatoire'
                      : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Justificatif (facultatif)',
                  hint: 'Ex. : certificat médical du 02/12',
                  controller: _justificatif,
                ),
                const SizedBox(height: 24),
                CustomButton(
                  label: 'Envoyer',
                  isLoading: _envoi,
                  onPressed: () => _envoyer(a),
                ),
                const SizedBox(height: 8),
                const Text('Une réclamation par absence.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.neutral, fontSize: 12)),
              ]),
            );
          },
        ),
      ),
    );
  }
}
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/analyse_progression.dart';
import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/screens/enseignant/validation_appel_screen.dart';
import 'package:presentia/services/appel_visage_service.dart';
import 'package:presentia/services/seance_service.dart';

class AppelVisageScreen extends StatefulWidget {
  const AppelVisageScreen({super.key});
  @override
  State<AppelVisageScreen> createState() => _AppelVisageScreenState();
}

class _AppelVisageScreenState extends State<AppelVisageScreen> {
  XFile? _video;
  bool _analyse = false;
  String? _erreur;
  Future<List<Utilisateur>>? _groupe;

  Future<List<Utilisateur>> _chargerGroupe(String seanceId) async {
    final s = await SeanceService.seance(seanceId);
    return s == null
        ? <Utilisateur>[]
        : SeanceService.etudiantsDuGroupe(s.groupeId);
  }

  Widget _compteurPhotos() => FutureBuilder<List<Utilisateur>>(
        future: _groupe,
        builder: (context, snap) {
          final liste = snap.data;
          if (liste == null) return const SizedBox.shrink();
          final avec = liste.where((e) => e.visageEnregistre).length;
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              '$avec étudiants avec photo · ${liste.length - avec} sans photo',
              textAlign: TextAlign.center,
              style: styleTitre,
            ),
          );
        },
      );

  Future<void> _choisir(ImageSource source) async {
    final f = await ImagePicker()
        .pickVideo(source: source, maxDuration: const Duration(seconds: 15));
    if (f != null) setState(() {
      _video = f;
      _erreur = null;
    });
  }

  Future<void> _envoyer(String seanceId) async {
    setState(() {
      _analyse = true;
      _erreur = null;
    });
    try {
      final r = await analyserVideo(
          seanceId: seanceId, cheminVideo: _video!.path);
      if (!mounted) return;
      setState(() => _analyse = false);
      Navigator.pushNamed(context, AppRoutes.validationAppel,
          arguments: ValidationAppelArgs(seanceId, r.lignes,
              r.visagesNonIdentifies, Methode.visage, r.simule));
    } on ApiException catch (e) {
      if (mounted) setState(() {
        _analyse = false;
        _erreur = e.message;
      });
    } on UnsupportedError {
      if (mounted) setState(() {
        _analyse = false;
        _erreur = "L'envoi d'une vidéo n'est pas possible dans Chrome : "
            'testez sur un téléphone Android.';
      });
    } catch (e) {
      if (mounted) setState(() {
        _analyse = false;
        _erreur = messageErreur(e);
      });
    }
  }

  /// Test sans serveur ni fichier (mode debug seulement).
  Future<void> _simuler(String seanceId) async {
    try {
      final r = await reponseSimulee(seanceId);
      if (!mounted) return;
      Navigator.pushNamed(context, AppRoutes.validationAppel,
          arguments: ValidationAppelArgs(seanceId, r.lignes,
              r.visagesNonIdentifies, Methode.visage, r.simule));
    } catch (e) {
      if (mounted) setState(() => _erreur = messageErreur(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final seanceId = AppRoutes.lireArgument<String>(context);
    _groupe ??= _chargerGroupe(seanceId);
    return Scaffold(
      appBar: const EnseignantAppBar(
          titre: 'Appel par visages', sousTitre: 'Filmez la classe'),
      body: _analyse
          ? const AnalyseProgression()
          : Largeur(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const Text(
            'Filmez la classe pendant 10 à 15 secondes, en balayant '
            'lentement les rangs, à 1,5 ou 2 mètres.',
            style: styleTitre,
          ),
          _compteurPhotos(),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Icon(_video == null ? Icons.videocam_outlined : Icons.movie,
                    size: 56, color: AppColors.primary),
                const SizedBox(height: 8),
                Text(_video == null ? 'Aucune vidéo choisie' : _video!.name,
                    textAlign: TextAlign.center),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: CustomButton(
                label: 'Filmer la classe',
                icon: Icons.videocam,
                color: AppColors.accent,
                onPressed:
                    _analyse ? null : () => _choisir(ImageSource.camera),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CustomButton(
                label: 'Choisir une vidéo',
                icon: Icons.video_library_outlined,
                outlined: true,
                onPressed:
                    _analyse ? null : () => _choisir(ImageSource.gallery),
              ),
            ),
          ]),
          const SizedBox(height: 20),
          for (final etape in const [
            'Extraction de 4 images nettes',
            'Détection des visages',
            'Comparaison avec les photos des étudiants',
          ])
            ListTile(
              dense: true,
              leading: const Icon(Icons.check_circle_outline,
                  color: AppColors.neutral),
              title: Text(etape),
            ),
          if (_erreur != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_erreur!,
                  style: const TextStyle(color: AppColors.absent)),
            ),
          const SizedBox(height: 16),
          CustomButton(
            label: 'Envoyer et analyser',
            isLoading: _analyse,
            onPressed: _video == null || _analyse
                ? null
                : () => _envoyer(seanceId),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 8),
            CustomButton(
              label: 'Tester avec une réponse simulée',
              outlined: true,
              onPressed: _analyse ? null : () => _simuler(seanceId),
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Le serveur supprime la vidéo dès l\'analyse terminée.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.neutral, fontSize: 12),
          ),
        ]),
      ),
    );
  }
}
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/analyse_progression.dart';
import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/decor.dart';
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
          Widget tuile(int n, String texte) => Expanded(
                child: Card(
                  margin: const EdgeInsets.all(6),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(children: [
                      Text('$n',
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF5B21B6))),
                      Text(texte, textAlign: TextAlign.center),
                    ]),
                  ),
                ),
              );
          return Row(children: [
            tuile(avec, 'étudiants avec photo'),
            tuile(liste.length - avec, 'sans photo'),
          ]);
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
          ? const Column(children: [
              SizedBox(height: 24),
              Orbite(
                child: Icon(Icons.radar, size: 130, color: Color(0xFF7C3AED)),
              ),
              Expanded(child: AnalyseProgression()),
            ])
          : Largeur(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _compteurPhotos(),
          const SizedBox(height: 16),
          Center(
            child: Orbite(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _choisir(ImageSource.camera),
                  child: Ink(
                    width: 156,
                    height: 156,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, gradient: degradeViolet),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.face_retouching_natural,
                            size: 60, color: Colors.white),
                        SizedBox(height: 6),
                        Text('Filmer la classe',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          CustomButton(
            label: 'Choisir une vidéo',
            icon: Icons.video_library_outlined,
            outlined: true,
            onPressed: () => _choisir(ImageSource.gallery),
          ),
          const SizedBox(height: 8),
          Text(_video == null ? 'Aucune vidéo choisie' : _video!.name,
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          const Text(
            'Filmez la classe pendant 10 à 15 secondes, en balayant '
            'lentement les rangs, à 1,5 ou 2 mètres.',
            textAlign: TextAlign.center,
            style: styleTitre,
          ),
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

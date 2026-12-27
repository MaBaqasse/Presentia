import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/utilisateur.dart';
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
              style: const TextStyle(
                  color: C.texte, fontWeight: FontWeight.bold),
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
    return DecorP3(
      child: Scaffold(
        appBar: const BarreP3(
            titre: 'Appel par visages', sousTitre: 'Filmez la classe'),
        body: _analyse
            ? const AnalyseVisage()
            : Largeur(
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  _compteurPhotos(),
                  const SizedBox(height: 8),
                  Center(
                    child: BoutonOnde(
                      label: 'Filmer\nla classe',
                      onTap: () => _choisir(ImageSource.camera),
                    ),
                  ),
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.video_library_outlined),
                      label: const Text('Choisir une vidéo'),
                      onPressed: () => _choisir(ImageSource.gallery),
                    ),
                  ),
                  CarteVerre(
                    child: Row(children: [
                      Halo(
                          icone: _video == null
                              ? Icons.videocam_outlined
                              : Icons.movie),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                            _video == null
                                ? 'Aucune vidéo choisie'
                                : _video!.name,
                            style: const TextStyle(
                                color: C.texte, fontWeight: FontWeight.bold)),
                      ),
                    ]),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Filmez la classe pendant 10 à 15 secondes, en balayant '
                      'lentement les rangs, à 1,5 ou 2 mètres.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: C.doux),
                    ),
                  ),
                  if (_erreur != null)
                    CarteVerre(
                      child: Row(children: [
                        const Icon(Icons.error_outline,
                            color: Color(0xFFB3261E)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_erreur!,
                              style:
                                  const TextStyle(color: Color(0xFFB3261E))),
                        ),
                      ]),
                    ),
                  const SizedBox(height: 8),
                  Reflet(
                    child: CustomButton(
                      label: 'Envoyer et analyser',
                      isLoading: _analyse,
                      onPressed:
                          _video == null ? null : () => _envoyer(seanceId),
                    ),
                  ),
                  if (kDebugMode) ...[
                    const SizedBox(height: 8),
                    CustomButton(
                      label: 'Tester avec une réponse simulée',
                      outlined: true,
                      onPressed: () => _simuler(seanceId),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'Le serveur supprime la vidéo dès l\'analyse terminée.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: C.doux, fontSize: 12),
                  ),
                ]),
              ),
      ),
    );
  }
}

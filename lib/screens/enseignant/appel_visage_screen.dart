import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/analyse_progression.dart';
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

  /// Zone 1 : qui peut être reconnu.
  Widget _compteurPhotos() => FutureBuilder<List<Utilisateur>>(
        future: _groupe,
        builder: (context, snap) {
          final liste = snap.data;
          if (liste == null) return const SizedBox.shrink();
          final avec = liste.where((e) => e.visageEnregistre).length;
          return Entree(
            child: CarteVerre(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: ResumeCompact(
                icone: Icons.groups_outlined,
                nombre: avec,
                total: liste.length,
                legende: 'avec photo',
                details: [
                  if (liste.length > avec) '${liste.length - avec} sans photo',
                ],
              ),
            ),
          );
        },
      );

  /// Zone 2 : filmer ou choisir la vidéo.
  Widget _zoneVideo() {
    final video = _video;
    return CarteVerre(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: a, child: child),
          ),
          child: video == null
              ? Column(key: const ValueKey('vide'), children: [
                  _BoutonFilmer(onTap: () => _choisir(ImageSource.camera)),
                  TextButton.icon(
                    icon: const Icon(Icons.video_library_outlined),
                    label: const Text('ou choisir une vidéo'),
                    onPressed: () => _choisir(ImageSource.gallery),
                  ),
                ])
              : Column(key: const ValueKey('choisie'), children: [
                  const SizedBox(height: 14),
                  const Flottant(child: Halo(icone: Icons.check_rounded)),
                  const SizedBox(height: 10),
                  Text('Vidéo prête',
                      style: TextStyle(
                          color: C.texte,
                          fontSize: 17,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(video.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: C.doux, fontSize: 12)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    TextButton.icon(
                      icon: const Icon(Icons.videocam_outlined),
                      label: const Text('Refilmer'),
                      onPressed: () => _choisir(ImageSource.camera),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.video_library_outlined),
                      label: const Text('Autre vidéo'),
                      onPressed: () => _choisir(ImageSource.gallery),
                    ),
                  ]),
                ]),
        ),
      ),
    );
  }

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
        appBar: const EnTete(
            titre: 'Appel par visages', sousTitre: 'Filmez la classe'),
        body: _analyse
            ? const AnalyseProgression()
            : Largeur(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                    children: [
                      _compteurPhotos(),
                      Entree(rang: 1, child: _zoneVideo()),
                      // Zone 3 : les trois conseils.
                      const Entree(
                        rang: 2,
                        child: Astuces([
                          Astuce(Icons.timelapse, '10 à 15 secondes',
                              'La durée idéale de la vidéo'),
                          Astuce(Icons.phone_android, 'Balayez lentement',
                              'Passez sur tous les rangs'),
                          Astuce(Icons.straighten, '1,5 à 2 mètres',
                              'La distance avec les étudiants'),
                          Astuce(Icons.lock_outline, 'Vie privée',
                              'La vidéo est supprimée après l\'analyse'),
                        ]),
                      ),
                      const SizedBox(height: 18),
                      if (_erreur != null) ...[
                        Bandeau(_erreur!),
                        const SizedBox(height: 12),
                      ],
                      Entree(
                        rang: 3,
                        child: Reflet(
                          child: CustomButton(
                            label: 'Envoyer et analyser',
                            icon: Icons.auto_awesome,
                            isLoading: _analyse,
                            onPressed: _video == null
                                ? null
                                : () => _envoyer(seanceId),
                          ),
                        ),
                      ),
                      if (kDebugMode)
                        Center(
                          child: TextButton(
                            onPressed: () => _simuler(seanceId),
                            child:
                                const Text('Tester avec une réponse simulée'),
                          ),
                        ),
                    ]),
              ),
      ),
    );
  }
}

/// Grand bouton rond « Filmer la classe » : il respire et émet des ondes.
class _BoutonFilmer extends StatelessWidget {
  const _BoutonFilmer({required this.onTap});
  final VoidCallback onTap;

  Widget _onde(double t) => Container(
        width: 150 + 100 * t,
        height: 150 + 100 * t,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color: C.violet.withValues(alpha: 0.6 * (1 - t)), width: 1.5),
          color: C.violet.withValues(alpha: 0.07 * (1 - t)),
        ),
      );

  Widget _disque() => Semantics(
        button: true,
        child: Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7C3AED), Color(0xFF4C1AA8)],
            ),
            boxShadow: [
              BoxShadow(
                  color: C.violet.withValues(alpha: 0.55),
                  blurRadius: 40,
                  spreadRadius: 8),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.videocam_outlined,
                        color: Colors.white, size: 42),
                    SizedBox(height: 6),
                    Text('Filmer\nla classe',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            height: 1.2,
                            fontSize: 15,
                            fontWeight: FontWeight.w800)),
                  ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 260,
        height: 260,
        child: Stack(alignment: Alignment.center, children: [
          IgnorePointer(
            child: Boucle(
              duree: const Duration(seconds: 3),
              builder: (context, t) => Stack(
                  alignment: Alignment.center,
                  children: [
                    for (var k = 0; k < 3; k++) _onde((t + k / 3) % 1),
                  ]),
            ),
          ),
          Boucle(
            duree: const Duration(milliseconds: 1500),
            allerRetour: true,
            builder: (context, t) => Transform.scale(
              scale: 1 + 0.06 * Curves.easeInOut.transform(t),
              child: Anneau(ecart: 14, child: _disque()),
            ),
          ),
        ]),
      );
}

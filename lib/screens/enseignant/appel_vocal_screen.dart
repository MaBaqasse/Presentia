import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/screens/enseignant/validation_appel_screen.dart';
import 'package:presentia/services/appel_visage_service.dart';
import 'package:presentia/services/appel_vocal_service.dart';
import 'package:record/record.dart';

/// Appel vocal : l'enseignant dicte « nom + présent/absent », le serveur
/// (Whisper) transcrit, puis l'enseignant corrige dans l'écran de validation.
class AppelVocalScreen extends StatefulWidget {
  const AppelVocalScreen({super.key});

  @override
  State<AppelVocalScreen> createState() => _AppelVocalScreenState();
}

class _AppelVocalScreenState extends State<AppelVocalScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  Timer? _timer;
  bool _enCours = false;
  bool _analyse = false;

  /// Posé AVANT le premier `await` d'une action : bloque un deuxième appui
  /// (le micro ou « Arrêter et analyser ») tant que la première n'est pas finie.
  bool _occupe = false;
  int _secondes = 0;
  String? _chemin; // fichier WAV enregistré (null si micro indisponible)
  String? _erreur;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _supprimerAudio();
    super.dispose();
  }

  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  /// L'audio ne reste jamais sur le téléphone après l'analyse.
  Future<void> _supprimerAudio() async {
    final chemin = _chemin;
    _chemin = null;
    if (chemin == null) return;
    try {
      await File(chemin).delete();
    } catch (_) {
      // déjà supprimé
    }
  }

  Future<void> _basculer() async {
    if (_occupe || _analyse) return;
    _occupe = true; // avant le premier await
    try {
      if (_enCours) {
        await _arreter();
      } else {
        await _demarrer();
      }
    } finally {
      _occupe = false;
    }
  }

  Future<void> _demarrer() async {
    await _supprimerAudio();
    try {
      if (await _recorder.hasPermission()) {
        final chemin = '${Directory.systemTemp.path}/appel_'
            '${DateTime.now().millisecondsSinceEpoch}.wav';
        // WAV 16 kHz mono : le format lu directement par le serveur
        await _recorder.start(
          const RecordConfig(
            encoder: AudioEncoder.wav,
            sampleRate: 16000,
            numChannels: 1,
          ),
          path: chemin,
        );
        _chemin = chemin;
      } else {
        _message('Micro non autorisé : enregistrement simulé.');
      }
    } catch (_) {
      _message('Micro indisponible : enregistrement simulé.');
    }
    if (!mounted) return;
    _timer?.cancel();
    setState(() {
      _secondes = 0;
      _enCours = true;
      _erreur = null;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _secondes++);
    });
  }

  Future<void> _arreter() async {
    _timer?.cancel();
    try {
      if (await _recorder.isRecording()) {
        _chemin = await _recorder.stop() ?? _chemin;
      }
    } catch (_) {
      // micro simulé : rien à arrêter
    }
    if (mounted) setState(() => _enCours = false);
  }

  Future<void> _analyser(String seanceId) async {
    if (_occupe || _analyse) return;
    if (_secondes == 0) {
      _message('Appuyez sur le micro et dictez les noms d\'abord.');
      return;
    }
    _occupe = true; // avant le premier await : un 2e appui est ignoré
    setState(() {
      _analyse = true;
      _erreur = null;
    });
    try {
      if (_enCours) await _arreter();
      final chemin = _chemin;
      // Micro refusé ou indisponible (chemin == null) : réponse simulée, comme
      // quand le serveur est injoignable en mode hors ligne.
      final resultat = chemin == null
          ? ResultatAppelVocal(
              lignes: (await reponseSimulee(seanceId)).lignes,
              simule: true,
            )
          : await analyserAudio(seanceId: seanceId, cheminAudio: chemin);
      if (!mounted) return;
      if (resultat.simule) {
        _message('Mode démonstration : transcription simulée');
      }
      Navigator.pushNamed(
        context,
        AppRoutes.validationAppel,
        arguments: ValidationAppelArgs(
          seanceId,
          resultat.lignes,
          0,
          Methode.vocale,
          resultat.simule, // l'écran de validation affiche le bandeau « simulé »
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _erreur = '${e.message}\n'
            'L\'enregistrement a été supprimé : refaites l\'appel.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _erreur = 'Impossible d\'analyser l\'appel : $e\n'
            'L\'enregistrement a été supprimé : refaites l\'appel.');
      }
    } finally {
      // L'audio ne reste jamais sur le téléphone : succès comme erreur.
      await _supprimerAudio();
      _occupe = false;
      if (mounted) {
        setState(() {
          _analyse = false;
          _secondes = 0;
        });
      }
    }
  }

  String get _chrono {
    final m = (_secondes ~/ 60).toString().padLeft(2, '0');
    final s = (_secondes % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _micro() {
    final bouton = Container(
      width: 150,
      height: 150,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7C3AED), Color(0xFF4C1AA8)],
        ),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: ombreCarte,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _basculer,
          child: Icon(
            _enCours ? Icons.stop : Icons.mic,
            size: 64,
            color: Colors.white,
          ),
        ),
      ),
    );
    return _enCours
        ? Pulsation(
            child: Anneau(
                duree: const Duration(milliseconds: 1400), child: bouton))
        : Flottant(child: Anneau(child: bouton));
  }

  @override
  Widget build(BuildContext context) {
    final seanceId = AppRoutes.lireArgument<String>(context);
    final texte = Theme.of(context).textTheme;

    return DecorP3(
      child: Scaffold(
      appBar: const EnseignantAppBar(
        titre: 'Appel vocal',
        sousTitre: 'Dictez les noms des étudiants',
      ),
      body: Largeur(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, contraintes) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(minHeight: contraintes.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                const Entree(
                  child: Astuces([
                    Astuce(Icons.record_voice_over_outlined, 'Dites le nom',
                        'De chaque étudiant, un par un'),
                    Astuce(Icons.rule, '«\u00A0Présent\u00A0» ou «\u00A0absent\u00A0»',
                        'Juste après le nom'),
                    Astuce(Icons.lightbulb_outline, 'Exemple',
                        '«\u00A0Idrissi Salma, présent\u00A0»'),
                    Astuce(Icons.verified_outlined, 'Vous validez',
                        'Avant tout enregistrement'),
                  ]),
                ),
                const Spacer(),
                SizedBox(
                  width: 210,
                  height: 210,
                  child: Center(child: _micro()),
                ),
                SizedBox(height: 36, child: _enCours ? const _Ondes() : null),
                const SizedBox(height: 20),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(scale: a, child: child),
                  ),
                  child: Text(_chrono,
                      key: ValueKey(_secondes),
                      style: texte.headlineMedium?.copyWith(
                          color: C.violetFonce, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 8),
                Text(
                  _analyse
                      ? 'Analyse en cours… (le premier appel est plus long)'
                      : (_enCours
                          ? 'Enregistrement en cours…'
                          : (_secondes == 0
                              ? 'Appuyez sur le micro pour commencer'
                              : 'Enregistrement terminé')),
                  textAlign: TextAlign.center,
                  style: texte.bodyMedium,
                ),
                if (_erreur != null) ...[
                  const SizedBox(height: 12),
                  Bandeau(_erreur!),
                ],
                const Spacer(),
                CustomButton(
                  label: 'Arrêter et analyser',
                  icon: Icons.graphic_eq,
                  isLoading: _analyse,
                  onPressed: () => _analyser(seanceId),
                ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),),
    );
  }
}

/// Barres sonores animées pendant l'enregistrement.
class _Ondes extends StatelessWidget {
  const _Ondes();

  @override
  Widget build(BuildContext context) => Boucle(
        duree: const Duration(milliseconds: 900),
        builder: (context, t) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 9; i++)
              Container(
                width: 5,
                height: 8 + 26 * (((t + i * 0.23) % 1) - 0.5).abs() * 2,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: C.violet,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      );
}

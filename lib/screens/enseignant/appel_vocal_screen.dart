import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:presentia/core/api/api_client.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';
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

  @override
  Widget build(BuildContext context) {
    final seanceId = AppRoutes.lireArgument<String>(context);
    final texte = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const EnseignantAppBar(
        titre: 'Appel vocal',
        sousTitre: 'Dictez les noms des étudiants',
      ),
      body: Largeur(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline,
                            color: AppColors.primaryDark),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Dites le nom de chaque étudiant, puis '
                            '«\u00A0présent\u00A0» ou «\u00A0absent\u00A0». '
                            'Exemple\u00A0: «\u00A0Idrissi Salma, présent\u00A0». '
                            'Vous validerez avant tout enregistrement.',
                            style: texte.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: _enCours ? 200 : 170,
                  height: _enCours ? 200 : 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent.withValues(alpha: 0.15),
                  ),
                  child: Center(
                    child: Material(
                      color: AppColors.accent,
                      shape: const CircleBorder(),
                      elevation: 4,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _basculer,
                        child: SizedBox(
                          width: 120,
                          height: 120,
                          child: Icon(
                            _enCours ? Icons.stop : Icons.mic,
                            size: 56,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(_chrono, style: texte.headlineMedium),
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
                  Text(
                    _erreur!,
                    textAlign: TextAlign.center,
                    style: texte.bodyMedium?.copyWith(color: AppColors.absent),
                  ),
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
    );
  }
}

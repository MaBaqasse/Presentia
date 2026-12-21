import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/screens/enseignant/enseignant_app_bar.dart';
import 'package:presentia/screens/enseignant/enseignant_widgets.dart';
import 'package:presentia/screens/enseignant/validation_appel_screen.dart';
import 'package:presentia/services/appel_visage_service.dart';
import 'package:record/record.dart';

/// Appel vocal : l'enseignant dicte « nom + présent/absent », puis l'analyse
/// propose des lignes que l'enseignant corrige dans l'écran de validation.
///
/// Semaine 2 : envoyer le fichier audio (_chemin) au serveur Whisper.
/// En attendant, l'analyse est simulée sur le vrai groupe de la séance.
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
  int _secondes = 0;
  String? _chemin; // fichier audio enregistré (null si micro indisponible)
  String? _erreur;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _basculer() async {
    if (_analyse) return;
    if (_enCours) {
      await _arreter();
    } else {
      await _demarrer();
    }
  }

  Future<void> _demarrer() async {
    try {
      if (await _recorder.hasPermission()) {
        final chemin = '${Directory.systemTemp.path}/appel_'
            '${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _recorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc),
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
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _secondes++);
    });
    setState(() {
      _enCours = true;
      _erreur = null;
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
    if (_analyse) return;
    if (_secondes == 0) {
      _message('Appuyez sur le micro et dictez les noms d\'abord.');
      return;
    }
    if (_enCours) await _arreter();
    if (!mounted) return;
    setState(() {
      _analyse = true;
      _erreur = null;
    });
    try {
      // Semaine 2 : envoyer _chemin à l'API (Whisper) et lire les lignes.
      final r = await reponseSimulee(seanceId);
      if (!mounted) return;
      setState(() => _analyse = false);
      _message('Mode démonstration : transcription simulée');
      Navigator.pushNamed(
        context,
        AppRoutes.validationAppel,
        arguments: ValidationAppelArgs(seanceId, r.lignes, 0, Methode.vocale),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _analyse = false;
        _erreur = 'Impossible d\'analyser l\'appel : $e';
      });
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
                            'Dictez le nom de chaque étudiant suivi de '
                            '« présent » ou « absent ». Vous validerez '
                            'avant tout enregistrement.',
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
                  _enCours
                      ? 'Enregistrement en cours…'
                      : (_secondes == 0
                          ? 'Appuyez sur le micro pour commencer'
                          : 'Enregistrement en pause'),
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

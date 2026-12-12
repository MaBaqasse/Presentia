import 'dart:async';

import 'package:flutter/material.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/app_bar_custom.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/data/mock_data.dart';

class AppelVocalScreen extends StatefulWidget {
  const AppelVocalScreen({super.key});

  @override
  State<AppelVocalScreen> createState() => _AppelVocalScreenState();
}

class _AppelVocalScreenState extends State<AppelVocalScreen> {
  Timer? _timer;
  bool _enCours = false;
  int _secondes = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Démarre ou arrête l'enregistrement (simulé en semaine 1)
  void _basculer() {
    if (_enCours) {
      _timer?.cancel();
      setState(() => _enCours = false);
    } else {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _secondes++);
      });
      setState(() => _enCours = true);
    }
  }

  void _analyser(String seanceId) {
    if (_secondes == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appuyez sur le micro et dictez les noms d\'abord.'),
        ),
      );
      return;
    }
    _timer?.cancel();
    setState(() => _enCours = false);
    Navigator.pushNamed(
      context,
      AppRoutes.validationAppel,
      arguments: seanceId,
    );
  }

  String get _chrono {
    final m = (_secondes ~/ 60).toString().padLeft(2, '0');
    final s = (_secondes % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    // TEMPORAIRE : P3 envoie encore l'objet entier (SeanceAffichee).
    // On accepte un String (la règle de P1) ; sinon on prend la première
    // séance de MockData pour pouvoir tester.
    final arg = ModalRoute.of(context)?.settings.arguments;
    final seance = (arg is String ? MockData.seanceParId(arg) : null) ??
        MockData.seances.first;
    final seanceId = seance.id;

    final module = MockData.moduleParId(seance.moduleId)?.nom ?? '';
    final groupe = MockData.groupeParId(seance.groupeId)?.nom ?? '';
    final texte = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const AppBarCustom(title: 'Appel vocal'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_note,
                      color: AppColors.primary),
                  title: Text('$module · $groupe'),
                  subtitle: Text(seance.horaire),
                ),
              ),
              const SizedBox(height: 12),
              Card(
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
              const Spacer(),
              CustomButton(
                label: 'Arrêter et analyser',
                icon: Icons.graphic_eq,
                onPressed: () => _analyser(seanceId),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

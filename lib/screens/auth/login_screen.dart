import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/custom_text_field.dart';
import 'package:presentia/services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    setState(() => _erreur = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _chargement = true);
    try {
      final user = await context
          .read<AuthService>()
          .seConnecter(_emailCtrl.text, _passwordCtrl.text);
      if (!mounted) return;
      // Ouvre l'accueil du role et efface l'ecran de connexion de l'historique.
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.accueilPour(user.role),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.message;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: CircleAvatar(
                        radius: 36,
                        backgroundColor: AppColors.primary,
                        child: Icon(Icons.mic, size: 36, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Présentia',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Faites l’appel avec votre voix.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.neutral),
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Bienvenue',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'E-mail',
                      controller: _emailCtrl,
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !_chargement,
                      validator: (v) {
                        final texte = (v ?? '').trim();
                        if (texte.isEmpty) return 'Saisissez votre e-mail.';
                        if (!texte.contains('@')) return 'E-mail invalide.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      label: 'Mot de passe',
                      controller: _passwordCtrl,
                      icon: Icons.lock_outline,
                      obscureText: true,
                      enabled: !_chargement,
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Saisissez votre mot de passe.'
                          : null,
                    ),
                    if (_erreur != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.absent.withValues(alpha: 0.1),
                          border: Border.all(color: AppColors.absent),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.absent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _erreur!,
                                style: const TextStyle(color: AppColors.absent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    CustomButton(
                      label: 'Se connecter',
                      isLoading: _chargement,
                      onPressed: _seConnecter,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Rôle détecté automatiquement',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.neutral, fontSize: 13),
                    ),
                    // Aide pour l'equipe : visible seulement en mode debug.
                    // A retirer en semaine 2, avec Firebase.
                    if (kDebugMode) ...[
                      const SizedBox(height: 24),
                      const Text(
                        'Comptes de test (mot de passe 123456) :\n'
                        'admin@univ.ma · enseignant1@univ.ma · etudiant1@univ.ma',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.neutral, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/widgets/decor.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/custom_text_field.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/widgets/reglages_serveur_dialog.dart';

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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = messageErreur(e);
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            const SizedBox(
              height: 340,
              width: double.infinity,
              child: DegradeEntete(),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, child) => Opacity(
                          opacity: v,
                          child: Transform.translate(
                              offset: Offset(0, 30 * (1 - v)), child: child),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              onLongPress: () =>
                                  afficherReglagesServeur(context),
                              child: Image.asset('assets/images/logo.png',
                                  width: 96, height: 96),
                            ),
                            const SizedBox(height: 16),
                            const Text('Bienvenue',
                                style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white)),
                            const Text('Connectez-vous à votre compte',
                                style: TextStyle(color: Colors.white70)),
                            const SizedBox(height: 24),
                            Card(
                              margin: EdgeInsets.zero,
                              elevation: 10,
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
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
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: _chargement
                          ? null
                          : () => Navigator.pushNamed(
                              context, AppRoutes.motDePasseOublie),
                      child: const Text('Mot de passe oublié ?'),
                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 40),
                            const Center(
                              child: Chip(
                                avatar: Icon(Icons.auto_awesome,
                                    size: 16, color: AppColors.primary),
                                label: Text('Rôle détecté automatiquement'),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Center(
                              child: Text('Présentia',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark)),
                            ),
                            const Center(
                              child: Text(
                                  'L’appel intelligent par la voix ou le visage',
                                  style: TextStyle(
                                      fontSize: 12, color: AppColors.neutral)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

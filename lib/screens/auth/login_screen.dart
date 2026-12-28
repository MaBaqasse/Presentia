import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/design.dart';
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
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: DecorP3(
          child: SingleChildScrollView(
            child: Column(
              children: [
                _entete(context),
                Transform.translate(
                  offset: const Offset(0, -26),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Entree(child: _formulaire(context)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Logo et nom, centrés. Appui long sur le logo : réglages du serveur.
  Widget _entete(BuildContext context) {
    final haut = MediaQuery.paddingOf(context).top;
    const sousTitre = 'L’appel intelligent, par la voix ou le visage';
    return Boucle(
      duree: const Duration(seconds: 5),
      builder: (context, t) => ClipPath(
        clipper: _Vague(t),
        child: _fondEntete(context, haut, sousTitre),
      ),
    );
  }

  Widget _fondEntete(BuildContext context, double haut, String sousTitre) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(gradient: degradeEntete),
      child: Stack(children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: Stack(fit: StackFit.expand, children: [
              Faisceau(couleur: Color(0x38FFFFFF)),
              Etincelles(couleur: Color(0xFFFFFFFF), nombre: 14),
            ]),
          ),
        ),
        Positioned(
          right: 12,
          top: haut + 8,
          child: const BoutonTheme(),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24, haut + 44, 24, 66),
          child: SizedBox(
            width: double.infinity,
            child: Column(children: [
              GestureDetector(
                onLongPress: () => afficherReglagesServeur(context),
                child: Flottant(
                  child: Anneau(
                    ecart: 10,
                    child: Container(
                      width: 108,
                      height: 108,
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                              color: Color(0x99E9DDFF),
                              blurRadius: 34,
                              spreadRadius: 4),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset('assets/images/logo.png'),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Entree(
                rang: 1,
                child: Text(
                  'Présentia',
                  style: TextStyle(
                    fontSize: 32,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // Le texte s'écrit tout seul à l'ouverture.
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: sousTitre.length),
                duration: const Duration(milliseconds: 1600),
                builder: (context, n, _) => Text(
                  sousTitre.substring(0, n),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 13, color: Color(0xFFDDD6FE)),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _formulaire(BuildContext context) {
    return CarteVerre(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
                    Text(
                      'Connexion',
                      style: TextStyle(
                          color: C.texte,
                          fontSize: 20,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'E-mail',
                      sansEtiquette: true,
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
                      sansEtiquette: true,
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
                      Bandeau(_erreur!),
                    ],
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _chargement
                            ? null
                            : () => Navigator.pushNamed(
                                context, AppRoutes.motDePasseOublie),
                        child: const Text('Mot de passe oublié ?'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Reflet(
                      child: CustomButton(
                        label: 'Se connecter',
                        isLoading: _chargement,
                        onPressed: _seConnecter,
                      ),
                    ),
          ],
        ),
      ),
    );
  }
}

/// Bord bas en forme de vague qui ondule doucement.
class _Vague extends CustomClipper<Path> {
  _Vague(this.t);
  final double t;

  @override
  Path getClip(Size taille) {
    final chemin = Path()..lineTo(0, taille.height - 28);
    for (var x = 0.0; x <= taille.width; x += 6) {
      final angle = (x / taille.width + t) * 2 * math.pi;
      chemin.lineTo(x, taille.height - 28 + 14 * math.sin(angle));
    }
    return chemin
      ..lineTo(taille.width, taille.height - 28)
      ..lineTo(taille.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(_Vague ancien) => ancien.t != t;
}

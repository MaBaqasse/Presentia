import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/custom_text_field.dart';
import 'package:presentia/services/auth_service.dart';
import 'package:presentia/core/widgets/app_bar_custom.dart';

class MotDePasseOublieScreen extends StatefulWidget {
  const MotDePasseOublieScreen({super.key});

  @override
  State<MotDePasseOublieScreen> createState() => _MotDePasseOublieScreenState();
}

class _MotDePasseOublieScreenState extends State<MotDePasseOublieScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  bool _chargement = false;
  bool _envoye = false;
  String? _erreur;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    setState(() => _erreur = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _chargement = true);
    try {
      await context.read<AuthService>().envoyerReinitialisation(_emailCtrl.text);
      if (!mounted) return;
      setState(() {
        _envoye = true;
        _chargement = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.message;
        _chargement = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erreur = 'Une erreur est survenue. Réessayez.';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarCustom(title: 'Mot de passe oublié'),
      body: DecorP3(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Entree(
                  child: CarteVerre(
                    padding: const EdgeInsets.all(20),
                    child: _envoye ? _confirmation(context) : _formulaire(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _illustration(IconData icone) => Center(
        child: Flottant(
          child: Container(
            width: 96,
            height: 96,
            decoration:
                BoxDecoration(color: C.lav, shape: BoxShape.circle),
            child: Icon(icone, size: 48, color: C.violet),
          ),
        ),
      );

  Widget _formulaire() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _illustration(Icons.lock_reset),
          const SizedBox(height: 16),
          const Text(
            'Saisissez l’e-mail de votre compte. Nous vous enverrons un lien '
            'pour choisir un nouveau mot de passe.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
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
          if (_erreur != null) ...[
            const SizedBox(height: 12),
            Bandeau(_erreur!),
          ],
          const SizedBox(height: 20),
          CustomButton(
            label: 'Envoyer le lien',
            isLoading: _chargement,
            onPressed: _envoyer,
          ),
        ],
      ),
    );
  }

  Widget _confirmation(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _illustration(Icons.mark_email_read_outlined),
        const SizedBox(height: 16),
        const Text(
          'Si cette adresse correspond à un compte, un e-mail vient d’être '
          'envoyé. Pensez à vérifier vos courriers indésirables.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        CustomButton(
          label: 'Retour à la connexion',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
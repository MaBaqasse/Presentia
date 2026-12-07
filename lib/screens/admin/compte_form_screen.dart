import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/theme/app_theme.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/custom_text_field.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';

/// Écran 3 : Création d'un compte (et modification, si on lui passe un
/// Utilisateur en arguments de la route). Renvoie l'Utilisateur à l'écran
/// précédent avec Navigator.pop.
/// Semaine 2 : l'appel à l'API comptes.py remplacera ce retour local.
class CompteFormScreen extends StatefulWidget {
  const CompteFormScreen({super.key});

  @override
  State<CompteFormScreen> createState() => _CompteFormScreenState();
}

class _CompteFormScreenState extends State<CompteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  Role _role = Role.etudiant;
  String? _groupeId;
  Utilisateur? _existant;
  bool _initialise = false;

  bool get _modification => _existant != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialise) return;
    _initialise = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Utilisateur) {
      _existant = args;
      _nomCtrl.text = args.nom;
      _prenomCtrl.text = args.prenom;
      _emailCtrl.text = args.email;
      _role = args.role;
      _groupeId = args.groupeId;
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Validateurs
  // ---------------------------------------------------------------------------

  /// Valide un nom ou un prénom : obligatoire, 2 à 50 caractères,
  /// lettres (latines accentuées ou arabes), espaces, tirets et apostrophes.
  String? _validerNom(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Champ obligatoire';
    if (t.length < 2) return 'Minimum 2 caractères';
    if (t.length > 50) return 'Maximum 50 caractères';
    if (!RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF' -]+$").hasMatch(t)) {
      return 'Lettres, espaces, tirets et apostrophes uniquement';
    }
    return null;
  }

  /// Valide une adresse e-mail : obligatoire, longueur max 254,
  /// format `local@domaine.tld`.
  String? _validerEmail(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Champ obligatoire';
    if (t.length > 254) return 'E-mail trop long';
    if (!RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(t)) {
      return 'E-mail invalide';
    }
    return null;
  }

  /// Valide l'e-mail puis vérifie son unicité (hors modification).
  String? _emailUnique(String? v) {
    final erreur = _validerEmail(v);
    if (erreur != null) return erreur;
    if (_modification) return null;
    final t = v!.trim().toLowerCase();
    final existe = MockData.utilisateurs.any((u) => u.email.toLowerCase() == t);
    return existe ? 'Cet e-mail est déjà utilisé' : null;
  }

  void _enregistrer() {
    if (!_formKey.currentState!.validate()) return;
    final utilisateur = Utilisateur(
      id: _existant?.id ?? 'u-${DateTime.now().millisecondsSinceEpoch}',
      nom: _nomCtrl.text.trim(),
      prenom: _prenomCtrl.text.trim(),
      email: _emailCtrl.text.trim().toLowerCase(),
      role: _role,
      groupeId: _role == Role.etudiant ? _groupeId : null,
      actif: _existant?.actif ?? true,
      tokenFcm: _existant?.tokenFcm,
    );
    Navigator.pop(context, utilisateur);
  }

  Widget _titreSection(String texte) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          texte,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
      );

  Widget _choixRole(Role role, String label, IconData icone) {
    final actif = _role == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _role = role;
          if (role != Role.etudiant) _groupeId = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: actif
                ? AppColors.primary.withValues(alpha: 0.10)
                : Colors.white,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(
              color: actif
                  ? AppColors.primary
                  : AppColors.neutral.withValues(alpha: 0.3),
              width: actif ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icone,
                  color: actif ? AppColors.primary : AppColors.neutral),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: actif ? AppColors.primaryDark : AppColors.neutral,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AdminAppBar(
        title: _modification ? 'Modifier le compte' : 'Création d’un compte',
        subtitle: 'Espace administrateur',
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Icon(
                      _modification
                          ? Icons.manage_accounts_outlined
                          : Icons.person_add_alt_1,
                      size: 34,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _titreSection('Rôle'),
                Row(
                  children: [
                    _choixRole(Role.etudiant, 'Étudiant', Icons.school_outlined),
                    const SizedBox(width: 12),
                    _choixRole(
                        Role.enseignant, 'Enseignant', Icons.co_present_outlined),
                  ],
                ),
                const SizedBox(height: 24),
                _titreSection('Informations'),
                CustomTextField(
                  label: 'Nom',
                  controller: _nomCtrl,
                  icon: Icons.person_outline,
                  validator: _validerNom,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Prénom',
                  controller: _prenomCtrl,
                  icon: Icons.person_outline,
                  validator: _validerNom,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'E-mail',
                  controller: _emailCtrl,
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_modification,
                  validator: _emailUnique,
                ),
                if (_role == Role.etudiant) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _groupeId,
                    decoration: const InputDecoration(
                      labelText: 'Groupe',
                      prefixIcon: Icon(Icons.groups_outlined),
                    ),
                    items: [
                      for (final g in MockData.groupes)
                        DropdownMenuItem(value: g.id, child: Text(g.nom)),
                    ],
                    onChanged: (v) => _groupeId = v,
                    validator: (v) => v == null ? 'Choisissez un groupe' : null,
                  ),
                ],
                if (!_modification) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline,
                            size: 20, color: AppColors.primary),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Le mot de passe initial est généré par le serveur.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                CustomButton(
                  label: _modification ? 'Enregistrer' : 'Créer le compte',
                  onPressed: _enregistrer,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
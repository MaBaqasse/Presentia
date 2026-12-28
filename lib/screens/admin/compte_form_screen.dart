import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:presentia/core/errors/message_erreur.dart';
import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/theme/app_theme.dart';
import 'package:presentia/core/widgets/custom_button.dart';
import 'package:presentia/core/widgets/design.dart';
import 'package:presentia/core/widgets/custom_text_field.dart';
import 'package:presentia/models/groupe.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';
import 'package:presentia/screens/admin/dialogue_mot_de_passe.dart';
import 'package:presentia/screens/admin/photo_cache.dart';
import 'package:presentia/services/comptes_api.dart';
import 'package:presentia/services/firestore_service.dart';

/// Écran 3 : Création d'un compte (et modification, si on lui passe un
/// Utilisateur en arguments de la route). Renvoie l'Utilisateur à l'écran
/// précédent avec Navigator.pop.
///
/// Règle photo (étudiant) : obligatoire, sauf en modification si une
/// empreinte existe déjà (sans nouvelle photo, la photo actuelle est conservée).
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

  List<Groupe> _groupes = [];
  bool _groupesCharges = false;

  final _picker = ImagePicker();
  XFile? _photo;
  Uint8List? _photoOctets;
  bool _erreurPhoto = false;
  String? _erreurServeur;
  bool _verification = false;
  bool _envoi = false;

  bool get _modification => _existant != null;

  bool get _aUnePhoto =>
      _photoOctets != null ||
      (_existant != null &&
          (_existant!.visageEnregistre ||
              PhotoCache.de(_existant!.id) != null));

  @override
  void initState() {
    super.initState();
    FirestoreService.groupes().then((g) {
      if (mounted) {
        setState(() {
          _groupes = g;
          _groupesCharges = true;
        });
      }
    }).catchError((_) {
      if (mounted) setState(() => _groupesCharges = true);
    });
  }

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

  /// Texte lisible pour une erreur : le message de l'API comptes tel quel,
  /// sinon le message traduit par messageErreur (jamais le texte brut).
  String _texteErreur(Object e) =>
      e is ComptesException ? e.message : messageErreur(e);

  void _afficher(String texte) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte)));
  }

  // ---------------------------------------------------------------------------
  // Validateurs
  // ---------------------------------------------------------------------------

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

  String? _validerEmail(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Champ obligatoire';
    if (t.length > 254) return 'E-mail trop long';
    if (!RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(t)) {
      return 'E-mail invalide';
    }
    return null;
  }

  /// Le serveur répond 409 si l'e-mail existe déjà : on ne vérifie plus MockData.
  String? _emailUnique(String? v) => _validerEmail(v);

  Future<void> _enregistrer() async {
    if (_verification || _envoi) return;
    final formOk = _formKey.currentState!.validate();

    // Photo obligatoire pour un étudiant, sauf en modification s'il a déjà
    // une empreinte (la photo actuelle est alors conservée).
    final photoOk = _role != Role.etudiant ||
        _photoOctets != null ||
        (_modification && _existant!.visageEnregistre);
    if (!photoOk) setState(() => _erreurPhoto = true);
    if (!formOk || !photoOk) return;

    final nom = _nomCtrl.text.trim();
    final prenom = _prenomCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();
    final groupe = _role == Role.etudiant ? _groupeId : null;

    if (_modification) {
      setState(() => _envoi = true);
      try {
        await ComptesApi.modifier(
          uid: _existant!.id,
          prenom: prenom,
          nom: nom,
          groupeId: groupe,
          photo: _photoOctets,
        );
        if (!mounted) return;
        final u = Utilisateur(
          id: _existant!.id,
          nom: nom,
          prenom: prenom,
          email: _existant!.email,
          role: _role,
          groupeId: groupe,
          actif: _existant!.actif,
          tokenFcm: _existant!.tokenFcm,
          visageEnregistre:
              _photoOctets != null || _existant!.visageEnregistre,
        );
        if (_photoOctets != null) {
          PhotoCache.definir(u.id, _photoOctets!);
        }
        Navigator.pop(context, u);
      } catch (e) {
        if (!mounted) return;
        setState(() => _envoi = false);
        _afficher(_texteErreur(e));
      }
      return;
    }

    setState(() => _envoi = true);
    try {
      final res = await ComptesApi.creer(
        prenom: prenom,
        nom: nom,
        email: email,
        role: _role.name,
        groupeId: groupe,
        photo: _photoOctets,
      );
      if (!mounted) return;
      final u = Utilisateur(
        id: res.id,
        nom: nom,
        prenom: prenom,
        email: email,
        role: _role,
        groupeId: groupe,
        visageEnregistre: res.visageEnregistre,
      );
      if (_photoOctets != null) PhotoCache.definir(u.id, _photoOctets!);
      await afficherMotDePasse(
        context,
        titre: 'Compte créé',
        email: email,
        motDePasse: res.motDePasse,
      );
      if (!mounted) return;
      Navigator.pop(context, u);
    } catch (e) {
      if (!mounted) return;
      setState(() => _envoi = false);
      _afficher(_texteErreur(e));
    }
  }

  // ---------------------------------------------------------------------------
  // Photo du visage
  // ---------------------------------------------------------------------------

  Future<void> _choisirPhoto(ImageSource source) async {
    try {
      final f = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (f != null && mounted) {
        final octets = await f.readAsBytes();
        if (!mounted) return;
        setState(() => _verification = true);
        final erreur = await ComptesApi.verifierPhoto(octets);
        if (!mounted) return;
        setState(() {
          _verification = false;
          _erreurServeur = erreur;
          if (erreur == null) {
            _photo = f;
            _photoOctets = octets;
            _erreurPhoto = false;
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      // Sans ceci, une erreur réseau laisserait « Vérification… » affichée.
      setState(() => _verification = false);
      _afficher(_texteErreur(e));
    }
  }

  void _ouvrirChoixPhoto() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () {
                Navigator.pop(ctx);
                _choisirPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () {
                Navigator.pop(ctx);
                _choisirPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // En-tête profil (avatar + photo + messages)
  // ---------------------------------------------------------------------------

  Widget _enteteProfil() {
    final estEtudiant = _role == Role.etudiant;
    final octets = _photoOctets ??
        (_existant != null ? PhotoCache.de(_existant!.id) : null);
    final dejaEnregistre = _existant?.visageEnregistre ?? false;
    // Le rouge n'apparaît qu'à la création, ou si le serveur refuse la photo.
    final manque = estEtudiant &&
        ((_erreurPhoto && !_aUnePhoto) || _erreurServeur != null);
    final couleur = manque ? AppColors.absent : AppColors.primary;
    const taille = 120.0;

    final String titre;
    if (!estEtudiant) {
      titre = 'Compte enseignant';
    } else if (_photo != null) {
      titre = 'Photo validée';
    } else if (dejaEnregistre) {
      titre = 'Visage déjà enregistré';
    } else {
      titre = 'Ajouter la photo du visage';
    }

    final String sousTitre;
    if (!estEtudiant) {
      sousTitre = 'Aucune photo requise';
    } else if (_modification && dejaEnregistre) {
      sousTitre = 'Facultatif : sans nouvelle photo, '
          'la photo actuelle est conservée';
    } else {
      sousTitre = 'Visage de face, bien éclairé, une seule personne';
    }

    final avatar = Container(
      width: taille + 12,
      height: taille + 12,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [couleur, couleur.withValues(alpha: 0.3)],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: C.carte,
        ),
        child: CircleAvatar(
          radius: taille / 2,
          backgroundColor: AppColors.primary.withValues(alpha: 0.10),
          backgroundImage: octets != null ? MemoryImage(octets) : null,
          child: octets == null
              ? Icon(
                  !estEtudiant
                      ? Icons.co_present_outlined
                      : dejaEnregistre
                          ? Icons.face
                          : Icons.person_outline,
                  size: 56,
                  color: AppColors.primary,
                )
              : null,
        ),
      ),
    );

    return CarteVerre(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          children: [
            GestureDetector(
              onTap: estEtudiant && !_verification ? _ouvrirChoixPhoto : null,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  avatar,
                  if (estEtudiant)
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: couleur,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: Icon(
                          Icons.photo_camera,
                          size: 18,
                          color: C.carte,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (estEtudiant && _photo != null) ...[
                  Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppColors.present,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  titre,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: estEtudiant && _photo != null
                        ? AppColors.present
                        : AppColors.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              sousTitre,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.neutral),
            ),
            if (_verification) ...[
              const SizedBox(height: 12),
              const SizedBox(width: 180, child: LinearProgressIndicator()),
              const SizedBox(height: 6),
              Text(
                'Vérification de la photo…',
                style: TextStyle(fontSize: 12, color: AppColors.neutral),
              ),
            ],
            if (estEtudiant && _erreurServeur != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _erreurServeur!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.absent,
                  ),
                ),
              )
            else if (manque)
              Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Une photo du visage est obligatoire pour un étudiant',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.absent,
                  ),
                ),
              ),
            if (estEtudiant) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _verification ? null : _ouvrirChoixPhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(
                  octets == null
                      ? 'Prendre ou choisir une photo'
                      : 'Changer la photo',
                ),
              ),
              // Annule seulement la nouvelle sélection : la photo déjà
              // enregistrée n'est jamais supprimée.
              if (_photoOctets != null)
                TextButton(
                  onPressed: () => setState(() {
                    _photo = null;
                    _photoOctets = null;
                    _erreurServeur = null;
                  }),
                  child: const Text('Annuler la nouvelle photo'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _titreSection(String texte) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          texte,
          style: TextStyle(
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
        onTap: _modification
            ? null
            : () => setState(() {
                  _role = role;
                  if (role != Role.etudiant) {
                    _groupeId = null;
                    _photo = null;
                    _photoOctets = null;
                    _erreurPhoto = false;
                    _erreurServeur = null;
                  }
                }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: actif
                ? AppColors.primary.withValues(alpha: 0.10)
                : C.carte,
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
              Icon(icone, color: actif ? AppColors.primary : AppColors.neutral),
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
    final groupeValide =
        _groupes.any((g) => g.id == _groupeId) ? _groupeId : null;

    return Scaffold(
      appBar: AdminAppBar(
        title: _modification ? 'Modifier le compte' : 'Création d’un compte',
        subtitle: 'Espace administrateur',
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Entree(child: _enteteProfil()),
                    const SizedBox(height: 24),
                    _titreSection('Rôle'),
                    Row(
                      children: [
                        _choixRole(
                          Role.etudiant,
                          'Étudiant',
                          Icons.school_outlined,
                        ),
                        const SizedBox(width: 12),
                        _choixRole(
                          Role.enseignant,
                          'Enseignant',
                          Icons.co_present_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _titreSection('Informations'),
                    CarteVerre(
                      margin: EdgeInsets.zero,
                      padding: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                              if (!_groupesCharges)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: LinearProgressIndicator(),
                                )
                              else if (_groupes.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.absent
                                        .withValues(alpha: 0.08),
                                    borderRadius:
                                        BorderRadius.circular(AppTheme.radius),
                                    border: Border.all(
                                      color: AppColors.absent
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        size: 20,
                                        color: AppColors.absent,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Aucun groupe disponible. '
                                          'Vérifiez la connexion ou demandez '
                                          'à l\'administrateur de créer des groupes.',
                                          style: TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                DropdownButtonFormField<String>(
                                  initialValue: groupeValide,
                                  decoration: const InputDecoration(
                                    labelText: 'Groupe',
                                    prefixIcon: Icon(Icons.groups_outlined),
                                  ),
                                  items: [
                                    for (final g in _groupes)
                                      DropdownMenuItem(
                                        value: g.id,
                                        child: Text(g.nom),
                                      ),
                                  ],
                                  onChanged: (v) =>
                                      setState(() => _groupeId = v),
                                  validator: (v) => v == null
                                      ? 'Choisissez un groupe'
                                      : null,
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (!_modification) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(AppTheme.radius),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 20,
                              color: AppColors.primary,
                            ),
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
                      label: _envoi
                          ? (_modification ? 'Enregistrement…' : 'Création…')
                          : (_modification ? 'Enregistrer' : 'Créer le compte'),
                      onPressed: _enregistrer,
                    ),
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
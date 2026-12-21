import 'package:flutter/material.dart';

import 'package:presentia/core/routes/garde_route.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/screens/admin/admin_shell.dart';
import 'package:presentia/screens/admin/affectations_screen.dart';
import 'package:presentia/screens/admin/compte_form_screen.dart';
import 'package:presentia/screens/admin/comptes_screen.dart';
import 'package:presentia/screens/admin/stats_screen.dart';
import 'package:presentia/screens/auth/login_screen.dart';
import 'package:presentia/screens/auth/mot_de_passe_oublie_screen.dart';
import 'package:presentia/screens/enseignant/appel_visage_screen.dart';
import 'package:presentia/screens/enseignant/appel_vocal_screen.dart';
import 'package:presentia/screens/enseignant/enseignant_shell.dart';
import 'package:presentia/screens/enseignant/feuille_appel_screen.dart';
import 'package:presentia/screens/enseignant/reclamations_screen.dart';
import 'package:presentia/screens/enseignant/seances_screen.dart';
import 'package:presentia/screens/enseignant/validation_appel_screen.dart';
import 'package:presentia/screens/etudiant/mes_absences_screen.dart';
import 'package:presentia/screens/etudiant/reclamation_form_screen.dart';

class AppRoutes {
  static const login = '/login';
  static const comptes = '/admin/comptes';
  static const compteForm = '/admin/compte-form';
  static const affectations = '/admin/affectations';
  static const stats = '/admin/stats';
  static const seances = '/enseignant/seances';
  static const feuilleAppel = '/enseignant/feuille-appel';
  static const reclamations = '/enseignant/reclamations';
  static const appelVocal = '/enseignant/appel-vocal';
  static const validationAppel = '/enseignant/validation-appel';
  static const mesAbsences = '/etudiant/mes-absences';
  static const reclamationForm = '/etudiant/reclamation-form';
  static const adminHome = '/admin';
  static const enseignantHome = '/enseignant';
  static const appelVisage = '/enseignant/appel-visage';
  static const motDePasseOublie = '/mot-de-passe-oublie';

  static const _admin = {Role.admin};
  static const _enseignant = {Role.enseignant};
  static const _etudiant = {Role.etudiant};

  /// Ecran d'accueil de chaque role apres la connexion.
  static String accueilPour(Role role) => switch (role) {
        Role.admin => adminHome,
        Role.enseignant => enseignantHome,
        Role.etudiant => mesAbsences,
      };

  /// Lit l'argument de la route courante (voir la decision 1 du rapport).
  /// A appeler dans build() ou didChangeDependencies(), jamais dans initState().
  static T lireArgument<T>(BuildContext context) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is T) return arg;
    throw FlutterError(
      'Cet ecran attend un argument de type $T mais a recu : $arg.\n'
      'Ouvrez-le avec Navigator.pushNamed(context, route, arguments: ...).',
    );
  }

  /// Route -> rôles autorisés. Une route absente de cette table est publique
  /// (connexion, mot de passe oublié).
  static const Map<String, Set<Role>> rolesAutorises = {
    adminHome: _admin,
    comptes: _admin,
    compteForm: _admin,
    affectations: _admin,
    stats: _admin,
    enseignantHome: _enseignant,
    seances: _enseignant,
    feuilleAppel: _enseignant,
    reclamations: _enseignant,
    appelVocal: _enseignant,
    validationAppel: _enseignant,
    appelVisage: _enseignant,
    mesAbsences: _etudiant,
    reclamationForm: _etudiant,
  };

  /// Enveloppe chaque route protégée dans un contrôle de rôle.
  static Map<String, WidgetBuilder> _protegees(
      Map<String, WidgetBuilder> brutes) {
    return brutes.map((nom, builder) {
      final roles = rolesAutorises[nom];
      if (roles == null) return MapEntry(nom, builder);
      return MapEntry(
        nom,
        (context) => GardeRoute(roles: roles, builder: builder),
      );
    });
  }

  static final Map<String, WidgetBuilder> _brutes = {
    login: (context) => const LoginScreen(),
    comptes: (context) => const ComptesScreen(),
    compteForm: (context) => const CompteFormScreen(),
    affectations: (context) => const AffectationsScreen(),
    stats: (context) => const StatsScreen(),
    seances: (context) => const SeancesScreen(),
    feuilleAppel: (context) => const FeuilleAppelScreen(),
    reclamations: (context) => const ReclamationsScreen(),
    appelVocal: (context) => const AppelVocalScreen(),
    validationAppel: (context) => const ValidationAppelScreen(),
    mesAbsences: (context) => const MesAbsencesScreen(),
    reclamationForm: (context) => const ReclamationFormScreen(),
    adminHome: (context) => const AdminShell(),
    enseignantHome: (context) => const EnseignantShell(),
    appelVisage: (context) => const AppelVisageScreen(),
    motDePasseOublie: (context) => const MotDePasseOublieScreen(),
  };

  /// Table finale utilisée par MaterialApp (routes protégées par rôle).
  static final Map<String, WidgetBuilder> routes = _protegees(_brutes);
}
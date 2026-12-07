import 'package:presentia/models/affectation.dart';
import 'package:presentia/models/groupe.dart';
import 'package:presentia/models/module.dart';
import 'package:presentia/models/utilisateur.dart';

/// Données factices de la semaine 1.
/// En semaine 2, elles seront remplacées par Firestore.
class MockData {
  MockData._(); // empêche de créer un objet : on utilise MockData.xxx

  /// Mot de passe commun des comptes de test.
  static const motDePasseTest = '123456';

  static const List<Groupe> groupes = [
    Groupe(id: 'g1', nom: 'G1'),
    Groupe(id: 'g2', nom: 'G2'),
  ];

  static const List<Module> modules = [
    Module(id: 'm1', nom: 'Mobile'),
    Module(id: 'm2', nom: 'Réseaux'),
    Module(id: 'm3', nom: 'Bases de données'),
    Module(id: 'm4', nom: 'Génie logiciel'),
  ];

  static const List<Utilisateur> utilisateurs = [
    // Administrateur
    Utilisateur(
      id: 'u-admin',
      nom: 'Alami',
      prenom: 'Karim',
      email: 'admin@univ.ma',
      role: Role.admin,
    ),
    // Enseignants
    Utilisateur(
      id: 'u-ens1',
      nom: 'Haddad',
      prenom: 'Rachid',
      email: 'enseignant1@univ.ma',
      role: Role.enseignant,
    ),
    Utilisateur(
      id: 'u-ens2',
      nom: 'Berrada',
      prenom: 'Samira',
      email: 'enseignant2@univ.ma',
      role: Role.enseignant,
    ),
    // Étudiants du groupe G1
    Utilisateur(
      id: 'u-etu1',
      nom: 'Idrissi',
      prenom: 'Salma',
      email: 'etudiant1@univ.ma',
      role: Role.etudiant,
      groupeId: 'g1',
    ),
    Utilisateur(
      id: 'u-etu2',
      nom: 'Tazi',
      prenom: 'Youssef',
      email: 'etudiant2@univ.ma',
      role: Role.etudiant,
      groupeId: 'g1',
    ),
    Utilisateur(
      id: 'u-etu3',
      nom: 'Bennani',
      prenom: 'Omar',
      email: 'etudiant3@univ.ma',
      role: Role.etudiant,
      groupeId: 'g1',
    ),
    Utilisateur(
      id: 'u-etu4',
      nom: 'Alaoui',
      prenom: 'Nour',
      email: 'etudiant4@univ.ma',
      role: Role.etudiant,
      groupeId: 'g1',
    ),
    Utilisateur(
      id: 'u-etu5',
      nom: 'Chraibi',
      prenom: 'Adam',
      email: 'etudiant5@univ.ma',
      role: Role.etudiant,
      groupeId: 'g1',
    ),
    // Étudiants du groupe G2
    Utilisateur(
      id: 'u-etu6',
      nom: 'Fassi',
      prenom: 'Hiba',
      email: 'etudiant6@univ.ma',
      role: Role.etudiant,
      groupeId: 'g2',
    ),
    Utilisateur(
      id: 'u-etu7',
      nom: 'Lahlou',
      prenom: 'Yassine',
      email: 'etudiant7@univ.ma',
      role: Role.etudiant,
      groupeId: 'g2',
      actif: false, // pour voir un compte désactivé à l'écran
    ),
  ];

  static const List<Affectation> affectations = [
    Affectation(
        id: 'a1', enseignantId: 'u-ens1', moduleId: 'm1', groupeId: 'g1'),
    Affectation(
        id: 'a2', enseignantId: 'u-ens2', moduleId: 'm2', groupeId: 'g1'),
    Affectation(
        id: 'a3', enseignantId: 'u-ens1', moduleId: 'm1', groupeId: 'g2'),
  ];

  /// Nombre d'absences : groupeId -> (moduleId -> nombre).
  /// Sert au graphique en barres de l'écran Statistiques.
  static const Map<String, Map<String, int>> absencesParModule = {
    'g1': {'m1': 42, 'm2': 31, 'm3': 29, 'm4': 26}, // total : 128
    'g2': {'m1': 18, 'm2': 24, 'm3': 15, 'm4': 21}, // total : 78
  };

  // Raccourcis pratiques
  static List<Utilisateur> get etudiants =>
      utilisateurs.where((u) => u.role == Role.etudiant).toList();

  static List<Utilisateur> get enseignants =>
      utilisateurs.where((u) => u.role == Role.enseignant).toList();
}
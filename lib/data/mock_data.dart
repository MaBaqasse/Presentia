import 'package:presentia/models/affectation.dart';
import 'package:presentia/models/groupe.dart';
import 'package:presentia/models/module.dart';
import 'package:presentia/models/utilisateur.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/ligne_appel_vocal.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/models/seance.dart';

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
      visageEnregistre: true,
    ),
    Utilisateur(
      id: 'u-etu2',
      nom: 'Tazi',
      prenom: 'Youssef',
      email: 'etudiant2@univ.ma',
      role: Role.etudiant,
      groupeId: 'g1',
      visageEnregistre: true,
    ),
    Utilisateur(
      id: 'u-etu3',
      nom: 'Bennani',
      prenom: 'Omar',
      email: 'etudiant3@univ.ma',
      role: Role.etudiant,
      groupeId: 'g1',
      visageEnregistre: true,
    ),
    Utilisateur(
      id: 'u-etu4',
      nom: 'Alaoui',
      prenom: 'Nour',
      email: 'etudiant4@univ.ma',
      role: Role.etudiant,
      groupeId: 'g1',
      visageEnregistre: true,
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
      visageEnregistre: true,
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

    // ---------- Séances, absences, réclamations (P3, P4, P5) ----------

  static final List<Seance> seances = [
    // Enseignant 1 (Haddad Rachid)
    Seance(id: 's1', moduleId: 'm1', groupeId: 'g1', enseignantId: 'u-ens1',
        date: DateTime(2026, 12, 2), heureDebut: '08:30', heureFin: '10:30'),
    Seance(id: 's2', moduleId: 'm1', groupeId: 'g2', enseignantId: 'u-ens1',
        date: DateTime(2026, 12, 2), heureDebut: '14:30', heureFin: '16:30'),
    Seance(id: 's3', moduleId: 'm1', groupeId: 'g1', enseignantId: 'u-ens1',
        date: DateTime(2026, 11, 25), heureDebut: '08:30', heureFin: '10:30'),
    Seance(id: 's6', moduleId: 'm1', groupeId: 'g1', enseignantId: 'u-ens1',
        date: DateTime(2026, 11, 30), heureDebut: '08:30', heureFin: '10:30'),
    // Enseignant 2 (Berrada Samira)
    Seance(id: 's4', moduleId: 'm2', groupeId: 'g1', enseignantId: 'u-ens2',
        date: DateTime(2026, 12, 2), heureDebut: '10:45', heureFin: '12:45'),
    Seance(id: 's5', moduleId: 'm2', groupeId: 'g1', enseignantId: 'u-ens2',
        date: DateTime(2026, 11, 28), heureDebut: '10:45', heureFin: '12:45'),
  ];

  static Absence _abs(String seanceId, String etudiantId,
      StatutAbsence statut, DateTime date) {
    return Absence.creer(
      seanceId: seanceId,
      etudiantId: etudiantId,
      statut: statut,
      methode: Methode.manuelle,
      date: date,
    );
  }

  /// Séance s1 : feuille complète. Séances passées : absences seulement.
  static final List<Absence> absences = [
    _abs('s1', 'u-etu1', StatutAbsence.present, DateTime(2026, 12, 2, 10, 35)),
    _abs('s1', 'u-etu2', StatutAbsence.absent, DateTime(2026, 12, 2, 10, 35)),
    _abs('s1', 'u-etu3', StatutAbsence.present, DateTime(2026, 12, 2, 10, 35)),
    _abs('s1', 'u-etu4', StatutAbsence.present, DateTime(2026, 12, 2, 10, 35)),
    _abs('s1', 'u-etu5', StatutAbsence.absent, DateTime(2026, 12, 2, 10, 35)),
    // Pour le compte etudiant1 (Idrissi Salma) : les 3 situations de l'écran
    _abs('s6', 'u-etu1', StatutAbsence.absent, DateTime(2026, 11, 30, 10, 35)),
    _abs('s5', 'u-etu1', StatutAbsence.absent, DateTime(2026, 11, 28, 12, 50)),
    _abs('s3', 'u-etu1', StatutAbsence.annulee, DateTime(2026, 11, 25, 10, 35)),
    _abs('s5', 'u-etu4', StatutAbsence.annulee, DateTime(2026, 11, 28, 12, 50)),
  ];

  /// L'identifiant d'une réclamation est celui de son absence.
  static final List<Reclamation> reclamations = [
    Reclamation(
      id: 's1_u-etu2',
      seanceId: 's1',
      etudiantId: 'u-etu2',
      motif: 'J’étais en salle',
      date: DateTime(2026, 12, 2, 14, 0),
    ),
    Reclamation(
      id: 's5_u-etu1',
      seanceId: 's5',
      etudiantId: 'u-etu1',
      motif: 'Retard du transport',
      date: DateTime(2026, 11, 28, 15, 0),
    ),
    Reclamation(
      id: 's5_u-etu4',
      seanceId: 's5',
      etudiantId: 'u-etu4',
      motif: 'Rendez-vous médical',
      justificatif: 'Certificat médical du 28/11',
      statut: StatutReclamation.acceptee,
      reponse: 'Justificatif accepté',
      date: DateTime(2026, 11, 28, 15, 0),
    ),
    Reclamation(
      id: 's3_u-etu1',
      seanceId: 's3',
      etudiantId: 'u-etu1',
      motif: 'Problème de santé',
      statut: StatutReclamation.acceptee,
      date: DateTime(2026, 11, 25, 12, 0),
    ),
  ];

  /// Résultat simulé de l'analyse vocale de la séance s1 (écran Validation).
  static const List<LigneAppelVocal> lignesAppelVocal = [
    LigneAppelVocal(
        etudiantId: 'u-etu1', statut: StatutAbsence.present,
        confiance: 96, etat: EtatLigne.reconnu),
    LigneAppelVocal(
        etudiantId: 'u-etu2', statut: StatutAbsence.absent,
        confiance: 91, etat: EtatLigne.reconnu),
    LigneAppelVocal(
        entendu: 'benani omar', statut: StatutAbsence.absent,
        confiance: 62, etat: EtatLigne.aVerifier),
    LigneAppelVocal(etudiantId: 'u-etu5', etat: EtatLigne.nonTraite),
  ];

    /// Résultat simulé de l'appel par visages (séance s1, groupe G1, 4 images).
  static const List<LigneAppelVocal> lignesAppelVisage = [
    LigneAppelVocal(
      etudiantId: 'u-etu1',
      statut: StatutAbsence.present,
      confiance: 96,
      etat: EtatLigne.reconnu,
      methode: Methode.visage,
      vues: 4,
      nbImages: 4,
    ),
    LigneAppelVocal(
      etudiantId: 'u-etu2',
      statut: StatutAbsence.absent,
      etat: EtatLigne.nonReconnu,
      methode: Methode.visage,
      vues: 0,
      nbImages: 4,
    ),
    LigneAppelVocal(
      etudiantId: 'u-etu3',
      statut: StatutAbsence.present,
      confiance: 71,
      etat: EtatLigne.aVerifier,
      methode: Methode.visage,
      vues: 1,
      nbImages: 4,
    ),
    LigneAppelVocal(
      etudiantId: 'u-etu4',
      statut: StatutAbsence.present,
      confiance: 93,
      etat: EtatLigne.reconnu,
      methode: Methode.visage,
      vues: 3,
      nbImages: 4,
    ),
    LigneAppelVocal(
      etudiantId: 'u-etu5',
      etat: EtatLigne.sansPhoto,
      methode: Methode.visage,
    ),
  ];

  /// Visages détectés dans la vidéo qui ne ressemblent à aucun étudiant du groupe.
  static const int visagesNonIdentifies = 2;

  // ---------- Raccourcis pour les écrans ----------

  static List<Seance> seancesDeEnseignant(String enseignantId) =>
      seances.where((s) => s.enseignantId == enseignantId).toList();

  static List<Absence> absencesDeSeance(String seanceId) =>
      absences.where((a) => a.seanceId == seanceId).toList();

  static List<Absence> absencesDeEtudiant(String etudiantId) =>
      absences.where((a) => a.etudiantId == etudiantId).toList();

  static List<Reclamation> reclamationsDeEnseignant(String enseignantId) {
    final ids = seancesDeEnseignant(enseignantId).map((s) => s.id).toSet();
    return reclamations.where((r) => ids.contains(r.seanceId)).toList();
  }

    static Seance? seanceParId(String id) {
    for (final s in seances) {
      if (s.id == id) return s;
    }
    return null;
  }

  static Absence? absenceParId(String id) {
    for (final a in absences) {
      if (a.id == id) return a;
    }
    return null;
  }

  static Utilisateur? utilisateurParId(String id) {
    for (final u in utilisateurs) {
      if (u.id == id) return u;
    }
    return null;
  }

  static Module? moduleParId(String id) {
    for (final m in modules) {
      if (m.id == id) return m;
    }
    return null;
  }

  static Groupe? groupeParId(String id) {
    for (final g in groupes) {
      if (g.id == id) return g;
    }
    return null;
  }

  // Raccourcis pratiques
  static List<Utilisateur> get etudiants =>
      utilisateurs.where((u) => u.role == Role.etudiant).toList();

  static List<Utilisateur> get enseignants =>
      utilisateurs.where((u) => u.role == Role.enseignant).toList();
}
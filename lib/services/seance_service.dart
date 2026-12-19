import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/affectation.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/models/utilisateur.dart';

/// Accès Firestore de l'espace enseignant (Personne 3).
///
/// GUIDE POUR LES AUTRES ÉCRANS (aucun message nécessaire) :
/// - Séances d'un enseignant        : seancesDeEnseignant(uid)        (Stream)
/// - Une séance                     : seance(id)                      (Future)
/// - Absences d'une séance          : absencesDeSeance(seanceId)      (Stream)
/// - Absences d'un étudiant (P5)    : absencesDeEtudiant(uid)         (Stream)
/// - Réclamations d'un étudiant (P5): reclamationsDeEtudiant(uid)     (Stream)
/// - Déposer une réclamation (P5)   : deposerReclamation(Reclamation)
///   (id de la réclamation = id de son absence : une seule par absence)
/// - Réclamations à traiter (P4)    : reclamationsDeEnseignant(uid)   (Stream)
/// - Accepter / refuser (P4)        : traiterReclamation(r, statut, reponse)
///   (accepter passe l'absence à « annulée »)
/// - Après une validation IA (P4/P5): enregistrerResultatIA(seanceId:,
///   statuts: {idEtudiant: StatutAbsence}, methode: Methode.vocale ou visage)
/// - Appel manuel                   : enregistrerFeuille(List<Absence>)
/// Les identifiants des écrans suivent la règle de P1 : on passe un String
/// (id de séance) en argument de route, lu avec AppRoutes.lireArgument.
/// Collections : seances, absences (id = idSeance_idEtudiant),
/// reclamations (id = identifiant de l'absence), utilisateurs.
class SeanceService {
  SeanceService._();
  static final _db = FirebaseFirestore.instance;

  // ---------- Séances ----------

  static Stream<List<Seance>> seancesDeEnseignant(String enseignantId) => _db
          .collection('seances')
          .where('enseignantId', isEqualTo: enseignantId)
          .snapshots()
          .map((q) {
        final liste =
            q.docs.map((d) => Seance.fromMap(d.id, d.data())).toList();
        liste.sort((a, b) => b.date.compareTo(a.date));
        return liste;
      });

  static Future<Seance?> seance(String id) async {
    final d = await _db.collection('seances').doc(id).get();
    return d.exists ? Seance.fromMap(d.id, d.data()!) : null;
  }

  // ---------- Noms des modules et groupes (collections de P2) ----------

  static Future<Map<String, String>> noms(String collection) async {
    final q = await _db.collection(collection).get();
    return {
      for (final d in q.docs) d.id: (d.data()['nom'] ?? d.id).toString()
    };
  }

  // ---------- Séances de test (développement) ----------

  /// Crée 2 séances par affectation de l'enseignant (aujourd'hui et il y a
  /// 7 jours). Identifiants fixes : appuyer deux fois ne crée pas de doublons.
  static Future<int> genererSeancesDeTest(String enseignantId) async {
    final aff = await _db
        .collection('affectations')
        .where('enseignantId', isEqualTo: enseignantId)
        .get();
    final maintenant = DateTime.now();
    final batch = _db.batch();
    var nb = 0;
    for (final d in aff.docs) {
      final a = Affectation.fromMap(d.id, d.data());
      for (var i = 0; i < 2; i++) {
        final date = DateTime(maintenant.year, maintenant.month, maintenant.day)
            .subtract(Duration(days: 7 * i));
        final id = 'test_${a.id}_$i';
        final s = Seance(
          id: id,
          moduleId: a.moduleId,
          groupeId: a.groupeId,
          enseignantId: enseignantId,
          date: date,
          heureDebut: '08:30',
          heureFin: '10:30',
        );
        batch.set(_db.collection('seances').doc(id), s.toMap());
        nb++;
      }
    }
    await batch.commit();
    return nb;
  }

  // ---------- Étudiants du groupe ----------

  static Future<List<Utilisateur>> etudiantsDuGroupe(String groupeId) async {
    final q = await _db
        .collection('utilisateurs')
        .where('groupeId', isEqualTo: groupeId)
        .get();
    return q.docs
        .map((d) => Utilisateur.fromMap(d.id, d.data()))
        .where((u) => u.role == Role.etudiant && u.actif)
        .toList()
      ..sort((a, b) => a.nom.compareTo(b.nom));
  }

  // ---------- Absences ----------

  static Stream<List<Absence>> absencesDeSeance(String seanceId) => _db
      .collection('absences')
      .where('seanceId', isEqualTo: seanceId)
      .snapshots()
      .map((q) =>
          q.docs.map((d) => Absence.fromMap(d.id, d.data())).toList());

  /// Enregistre une feuille (manuelle, vocale ou visages) : même chemin
  /// pour les trois. L'identifiant idSeance_idEtudiant évite les doublons.
  static Future<void> enregistrerFeuille(List<Absence> absences) async {
    final batch = _db.batch();
    for (final a in absences) {
      batch.set(_db.collection('absences').doc(a.id), a.toMap());
    }
    await batch.commit();
  }

  /// Enregistre le résultat d'un appel par IA, validé par l'enseignant.
  /// [statuts] : identifiant de l'étudiant -> statut choisi (une entrée par
  /// étudiant à écrire). [methode] : Methode.vocale ou Methode.visage.
  /// Une absence déjà annulée (réclamation acceptée) n'est pas écrasée.
  static Future<void> enregistrerResultatIA({
    required String seanceId,
    required Map<String, StatutAbsence> statuts,
    required Methode methode,
  }) async {
    final existantes = await _db
        .collection('absences')
        .where('seanceId', isEqualTo: seanceId)
        .get();
    final annulees = <String>{};
    for (final d in existantes.docs) {
      final a = Absence.fromMap(d.id, d.data());
      if (a.statut == StatutAbsence.annulee) annulees.add(a.etudiantId);
    }
    final maintenant = DateTime.now();
    await enregistrerFeuille([
      for (final e in statuts.entries)
        if (!annulees.contains(e.key))
          Absence.creer(
            seanceId: seanceId,
            etudiantId: e.key,
            statut: e.value,
            methode: methode,
            date: maintenant,
          ),
    ]);
  }

  static Stream<List<Absence>> absencesDeEtudiant(String etudiantId) => _db
          .collection('absences')
          .where('etudiantId', isEqualTo: etudiantId)
          .snapshots()
          .map((q) {
        final liste =
            q.docs.map((d) => Absence.fromMap(d.id, d.data())).toList();
        liste.sort((a, b) => b.date.compareTo(a.date));
        return liste;
      });

  // ---------- Réclamations ----------

  static Stream<List<Reclamation>> reclamationsDeEnseignant(
      String enseignantId) async* {
    final seances = await _db
        .collection('seances')
        .where('enseignantId', isEqualTo: enseignantId)
        .get();
    final ids = seances.docs.map((d) => d.id).take(30).toList();
    if (ids.isEmpty) {
      yield [];
      return;
    }
    yield* _db
        .collection('reclamations')
        .where('seanceId', whereIn: ids)
        .snapshots()
        .map((q) =>
            q.docs.map((d) => Reclamation.fromMap(d.id, d.data())).toList());
  }

  /// Accepter : la réclamation est mise à jour et l'absence devient annulée.
  static Future<void> traiterReclamation(
    Reclamation r,
    StatutReclamation statut,
    String reponse,
  ) async {
    final batch = _db.batch();
    final maj = r.copyWith(statut: statut, reponse: reponse);
    batch.set(_db.collection('reclamations').doc(r.id), maj.toMap());
    if (statut == StatutReclamation.acceptee) {
      final ref = _db.collection('absences').doc(r.id);
      final doc = await ref.get();
      if (doc.exists) {
        final absence = Absence.fromMap(doc.id, doc.data()!);
        batch.set(
            ref, absence.copyWith(statut: StatutAbsence.annulee).toMap());
      }
    }
    await batch.commit();
  }

  static Stream<List<Reclamation>> reclamationsDeEtudiant(String etudiantId) =>
      _db
          .collection('reclamations')
          .where('etudiantId', isEqualTo: etudiantId)
          .snapshots()
          .map((q) =>
              q.docs.map((d) => Reclamation.fromMap(d.id, d.data())).toList());

  /// L'identifiant de la réclamation est celui de son absence :
  /// écrire deux fois remplace au lieu de dupliquer.
  static Future<void> deposerReclamation(Reclamation r) =>
      _db.collection('reclamations').doc(r.id).set(r.toMap());

  /// Nom de l'étudiant, module et date, pour afficher une réclamation.
  static Future<ContexteReclamation> contexteReclamation(Reclamation r) async {
    final u = await _db.collection('utilisateurs').doc(r.etudiantId).get();
    final nom = u.exists
        ? '${u.data()!['nom']} ${u.data()!['prenom']}'
        : r.etudiantId;
    final s = await seance(r.seanceId);
    var module = '';
    if (s != null) {
      final m = await _db.collection('modules').doc(s.moduleId).get();
      module =
          m.exists ? (m.data()!['nom'] ?? s.moduleId).toString() : s.moduleId;
    }
    return ContexteReclamation(nom, module, s?.date);
  }
}

class ContexteReclamation {
  final String etudiant;
  final String module;
  final DateTime? date;
  const ContexteReclamation(this.etudiant, this.module, this.date);
}
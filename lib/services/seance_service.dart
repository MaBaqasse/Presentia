import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/affectation.dart';
import 'package:presentia/models/reclamation.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/models/utilisateur.dart';

/// Accès Firestore de l'espace enseignant (Personne 3).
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
}
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:presentia/models/absence.dart';
import 'package:presentia/models/affectation.dart';
import 'package:presentia/models/groupe.dart';
import 'package:presentia/models/module.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/models/utilisateur.dart';

/// Accès à Firestore (lecture directe pour l'admin).
/// Les comptes sont créés et modifiés par l'API (comptes.py), jamais ici.
class FirestoreService {
  FirestoreService._();

  static final _db = FirebaseFirestore.instance;

  static List<T> _convertir<T>(
    QuerySnapshot<Map<String, dynamic>> snap,
    T Function(String, Map<String, dynamic>) depuis,
  ) {
    final liste = <T>[];
    for (final d in snap.docs) {
      try {
        liste.add(depuis(d.id, d.data()));
      } catch (_) {
        // Document incomplet : on l'ignore au lieu de planter l'écran.
      }
    }
    return liste;
  }

  // ---------- Utilisateurs ----------

  static Stream<List<Utilisateur>> utilisateurs() =>
      _db.collection('utilisateurs').snapshots().map((s) {
        final l = _convertir(s, Utilisateur.fromMap);
        l.sort((a, b) => a.nomComplet.toLowerCase()
            .compareTo(b.nomComplet.toLowerCase()));
        return l;
      });

  // ---------- Groupes et modules ----------

  static Future<List<Groupe>> groupes() async {
    final l = _convertir(await _db.collection('groupes').get(), Groupe.fromMap);
    l.sort((a, b) => a.nom.compareTo(b.nom));
    return l;
  }

  static Future<List<Module>> modules() async {
    final l = _convertir(await _db.collection('modules').get(), Module.fromMap);
    l.sort((a, b) => a.nom.compareTo(b.nom));
    return l;
  }

  // ---------- Affectations ----------

  static Stream<List<Affectation>> affectations() =>
      _db.collection('affectations').snapshots().map(
            (s) => _convertir(s, Affectation.fromMap),
          );

  /// Règle : un seul enseignant par couple (module, groupe).
  /// L'identifiant `moduleId_groupeId` garantit l'unicité ; la requête
  /// attrape aussi les anciennes affectations créées avec l'ancien format.
  /// Renvoie false si le couple a déjà un enseignant.
  static Future<bool> ajouterAffectation(Affectation a) async {
    final deja = await _db
        .collection('affectations')
        .where('moduleId', isEqualTo: a.moduleId)
        .where('groupeId', isEqualTo: a.groupeId)
        .limit(1)
        .get();
    if (deja.docs.isNotEmpty) return false;

    final id = '${a.moduleId}_${a.groupeId}';
    final ref = _db.collection('affectations').doc(id);
    if ((await ref.get()).exists) return false;
    await ref.set(a.toMap());
    return true;
  }

  static Future<void> supprimerAffectation(String id) =>
      _db.collection('affectations').doc(id).delete();

  // ---------- Séances et absences (lecture admin, pour les statistiques) ----------

  static Stream<List<Seance>> seances() =>
      _db.collection('seances').snapshots().map(
            (s) => _convertir(s, Seance.fromMap),
          );

  static Stream<List<Absence>> absences() =>
      _db.collection('absences').snapshots().map(
            (s) => _convertir(s, Absence.fromMap),
          );
}
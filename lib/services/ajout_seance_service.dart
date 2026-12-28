import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:presentia/models/affectation.dart';
import 'package:presentia/models/seance.dart';

class AjoutSeanceService {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Modules et groupes que l'administrateur a affectés à l'enseignant.
  static Future<List<Affectation>> affectationsDe(String enseignantId) async {
    final q = await _db
        .collection('affectations')
        .where('enseignantId', isEqualTo: enseignantId)
        .get();
    return q.docs.map((d) => Affectation.fromMap(d.id, d.data())).toList();
  }

  /// L'identifiant dépend du module, du groupe, de la date et de l'heure de
  /// début : enregistrer deux fois la même séance ne crée pas de doublon.
  static Future<void> ajouter(Seance s) {
    final id = '${s.enseignantId}_${s.moduleId}_${s.groupeId}_'
        '${s.date.year}-${s.date.month}-${s.date.day}_${s.heureDebut}';
    return _db.collection('seances').doc(id).set(s.toMap());
  }
}

class Affectation {
  final String id;
  final String enseignantId;
  final String moduleId;
  final String groupeId;

  const Affectation({
    required this.id,
    required this.enseignantId,
    required this.moduleId,
    required this.groupeId,
  });

  Map<String, dynamic> toMap() {
    return {
      'enseignantId': enseignantId,
      'moduleId': moduleId,
      'groupeId': groupeId,
    };
  }

  factory Affectation.fromMap(String id, Map<String, dynamic> map) {
    return Affectation(
      id: id,
      enseignantId: map['enseignantId'] as String,
      moduleId: map['moduleId'] as String,
      groupeId: map['groupeId'] as String,
    );
  }
}
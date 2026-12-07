class Module {
  final String id;
  final String nom;

  const Module({required this.id, required this.nom});

  Map<String, dynamic> toMap() => {'nom': nom};

  factory Module.fromMap(String id, Map<String, dynamic> map) {
    return Module(id: id, nom: map['nom'] as String);
  }
}
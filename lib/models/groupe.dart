class Groupe {
  final String id;
  final String nom;

  const Groupe({required this.id, required this.nom});

  Map<String, dynamic> toMap() => {'nom': nom};

  factory Groupe.fromMap(String id, Map<String, dynamic> map) {
    return Groupe(id: id, nom: map['nom'] as String);
  }
}
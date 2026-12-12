enum Role { admin, enseignant, etudiant }

class Utilisateur {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final Role role;
  final String? groupeId; // seulement pour les étudiants
  final bool actif;
  final String? tokenFcm; // semaine 2 (notifications)
  final bool visageEnregistre; // étudiants : une empreinte de visage existe

  const Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.role,
    this.groupeId,
    this.actif = true,
    this.tokenFcm,
    this.visageEnregistre = false,
  });

  String get nomComplet => '$nom $prenom';

  Utilisateur copyWith({bool? actif, bool? visageEnregistre}) {
    return Utilisateur(
      id: id,
      nom: nom,
      prenom: prenom,
      email: email,
      role: role,
      groupeId: groupeId,
      actif: actif ?? this.actif,
      tokenFcm: tokenFcm,
      visageEnregistre: visageEnregistre ?? this.visageEnregistre,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'prenom': prenom,
      'email': email,
      'role': role.name,
      'groupeId': groupeId,
      'actif': actif,
      'tokenFcm': tokenFcm,
      'visageEnregistre': visageEnregistre,
    };
  }

  factory Utilisateur.fromMap(String id, Map<String, dynamic> map) {
    return Utilisateur(
      id: id,
      nom: map['nom'] as String,
      prenom: map['prenom'] as String,
      email: map['email'] as String,
      role: Role.values.byName(map['role'] as String),
      groupeId: map['groupeId'] as String?,
      actif: map['actif'] as bool? ?? true,
      tokenFcm: map['tokenFcm'] as String?,
      visageEnregistre: map['visageEnregistre'] as bool? ?? false,
    );
  }
}
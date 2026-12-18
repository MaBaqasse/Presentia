import 'dart:typed_data';

/// Cache temporaire des photos, clé = id utilisateur.
/// La photo n'est jamais conservée côté serveur : comptes.py n'enregistre
/// que l'empreinte du visage, et Firebase Storage n'est pas utilisé (payant).
/// Ce cache, en mémoire seulement, permet d'afficher la photo dans l'app
/// pendant la session ; il est vidé à la fermeture de l'application.
class PhotoCache {
  PhotoCache._();
  static final Map<String, Uint8List> _photos = {};

  static Uint8List? de(String id) => _photos[id];
  static void definir(String id, Uint8List octets) => _photos[id] = octets;
  static void retirer(String id) => _photos.remove(id);
}
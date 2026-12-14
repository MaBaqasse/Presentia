import 'dart:typed_data';

/// Cache temporaire des photos, clé = id utilisateur.
/// Remplacé par une URL quand comptes.py sera branché.
class PhotoCache {
  PhotoCache._();
  static final Map<String, Uint8List> _photos = {};

  static Uint8List? de(String id) => _photos[id];
  static void definir(String id, Uint8List octets) => _photos[id] = octets;
  static void retirer(String id) => _photos.remove(id);
}
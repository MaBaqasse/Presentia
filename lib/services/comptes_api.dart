import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class ComptesApi {
  static const baseUrl = 'http://localhost:8000'; // émulateur Android : 10.0.2.2

  /// Renvoie null si la photo est valide, sinon le message d'erreur.
  static Future<String?> verifierPhoto(Uint8List octets) async {
    try {
      final req = http.MultipartRequest(
          'POST', Uri.parse('$baseUrl/comptes/verifier-photo'))
        ..files.add(http.MultipartFile.fromBytes('photo', octets,
            filename: 'photo.jpg'));
      final rep = await http.Response.fromStream(
          await req.send().timeout(const Duration(seconds: 15)));
      if (rep.statusCode == 200) return null;
      final detail = jsonDecode(rep.body)['detail'];
      return detail is String ? detail : 'Photo refusée';
    } catch (_) {
      return 'Serveur injoignable : impossible de vérifier la photo';
    }
  }
}
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class RemoveBgService {
  static const _endpoint = 'https://api.remove.bg/v1.0/removebg';
  static const _apiKey = 'DmQ1vYc7MbmRyFt5h1obhHop';

  /// Retourne les bytes de l'image détourée, ou null en cas d'échec.
  static Future<Uint8List?> removeBackground(File imageFile) async {
    final request = http.MultipartRequest('POST', Uri.parse(_endpoint))
      ..headers['X-Api-Key'] = _apiKey
      ..fields['size'] = 'auto'
      ..files.add(await http.MultipartFile.fromPath('image_file', imageFile.path));

    try {
      final response = await request.send();
      if (response.statusCode == 200) {
        return await response.stream.toBytes();
      } else {
        // Erreur silencieuse pour éviter les logs inutiles
        return null;
      }
    } catch (e) {
      // Erreur silencieuse pour éviter les logs inutiles
      return null;
    }
  }
}


import 'dart:io';

import 'package:cloudinary_public/cloudinary_public.dart';

class CloudinaryService {
  final CloudinaryPublic cloudinary;
  final _http = HttpClient();

  CloudinaryService() : cloudinary = CloudinaryPublic('ds6emyygd', 'djaye_app', 
    /*options: CloudinaryOptions(
      timeout: Duration(seconds: 15),
      debug: true,
    ),*/
  );

  Future<bool> _checkInternet() async {
    try {
      final request = await _http.getUrl(Uri.parse('https://cloudinary.com'));
      final response = await request.close();
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<String>> uploadImages(List<File> images, {int maxRetries = 2}) async {
    if (!await _checkInternet()) {
      throw Exception('Aucune connexion internet');
    }

    final successes = <String>[];
    for (final image in images) {
      try {
        final url = await _uploadWithRetry(image, maxRetries: maxRetries);
        successes.add(url);
      } catch (e, stack) {
        print('Échec final pour ${image.path}: $e\n$stack');
      }
    }
    return successes;
  }

  Future<String> _uploadWithRetry(File file, {int maxRetries = 2}) async {
    for (var i = 0; i < maxRetries; i++) {
      try {
        final response = await cloudinary.uploadFile(
          CloudinaryFile.fromFile(
            file.path,
            folder: 'djaye',
            resourceType: CloudinaryResourceType.Image,
          ),
        );
        return response.secureUrl;
      } catch (e) {
        if (i == maxRetries - 1) rethrow;
        await Future.delayed(Duration(seconds: 1 + i));
      }
    }
    throw Exception('Impossible de uploader après $maxRetries tentatives');
  }
}
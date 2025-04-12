import 'dart:io';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/foundation.dart';

class CloudinaryService {
  final cloudinary = CloudinaryPublic('ds6emyygd', 'djaye_app');

  Future<List<String>> uploadImages(List<File> images) async {
    List<String> imageUrls = [];
    
    try {
      for (var image in images) {
        final response = await cloudinary.uploadFile(
          CloudinaryFile.fromFile(image.path, 
            resourceType: CloudinaryResourceType.Image,
            folder: 'djaye'
          ),
        );
        imageUrls.add(response.secureUrl);
      }
      return imageUrls;
    } catch (e) {
      debugPrint('Erreur lors de l\'upload vers Cloudinary: $e');
      throw Exception('Échec de l\'upload des images');
    }
  }
}
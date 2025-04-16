import 'dart:io';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/foundation.dart';

class CloudinaryService {
  final cloudinary = CloudinaryPublic('ds6emyygd', 'djaye_app');

  Future<List<String>> uploadImages(List<File> images) async {
    if (images.isEmpty) {
      debugPrint('Aucune image à uploader');
      return [];
    }
    
    List<String> imageUrls = [];
    
    try {
      for (var image in images) {
        // Vérifier si le fichier existe et est accessible
        if (!await image.exists()) {
          debugPrint('Le fichier n\'existe pas: ${image.path}');
          continue;
        }
        
        final response = await cloudinary.uploadFile(
          CloudinaryFile.fromFile(
            image.path, 
            resourceType: CloudinaryResourceType.Image,
            folder: 'djaye'
          ),
        );
        
        if (response.secureUrl.isNotEmpty) {
          imageUrls.add(response.secureUrl);
        }
      }
      
      debugPrint('${imageUrls.length}/${images.length} images uploadées avec succès');
      return imageUrls;
    } catch (e) {
      debugPrint('Erreur lors de l\'upload vers Cloudinary: $e');
      // Si des images ont déjà été uploadées, retourne-les plutôt que de tout annuler
      if (imageUrls.isNotEmpty) {
        debugPrint('Retour des ${imageUrls.length} images uploadées avec succès');
        return imageUrls;
      }
      throw Exception('Échec de l\'upload des images: $e');
    }
  }
}
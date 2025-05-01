import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

class StorageService extends ChangeNotifier {
  final FirebaseStorage firebaseStorage = FirebaseStorage.instance;

  List<String> _imageUrls = [];
  bool _isLoading = false;
  bool _isUploading = false;

  List<String> get imagesUrls => _imageUrls;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;

  Future<void> fetchImages() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final ListResult result = await firebaseStorage.ref('uploaded_images/').listAll();
      final List<String> urls = await Future.wait(
        result.items.map((ref) => ref.getDownloadURL()).toList()
      );
      _imageUrls = urls;
    } catch (e) {
      debugPrint("Erreur lors de la récupération des images: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteImage(String imageUrl) async {
    try {
      _imageUrls.remove(imageUrl);
      final String path = extractPathFromUrl(imageUrl);
      await firebaseStorage.ref(path).delete();
      notifyListeners();
    } catch (e) {
      debugPrint("Erreur lors de la suppression de l'image: $e");
    }
  }

  String extractPathFromUrl(String url) {
    Uri uri = Uri.parse(url);
    return 'uploaded_images/${uri.pathSegments.last}';
  }

  Future<List<String>> uploadImages(List<File> images) async {
    _isUploading = true;
    notifyListeners();
    
    List<String> uploadedUrls = [];
    
    try {
      for (var image in images) {
        String fileName = 'uploaded_images/${DateTime.now().millisecondsSinceEpoch}_${uploadedUrls.length}.jpg';
        
        await firebaseStorage.ref(fileName).putFile(
          image,
          SettableMetadata(contentType: 'image/jpeg')
        );
        
        String downloadUrl = await firebaseStorage.ref(fileName).getDownloadURL();
        uploadedUrls.add(downloadUrl);
      }
      
      _imageUrls.addAll(uploadedUrls);
      notifyListeners();
      
      return uploadedUrls;
    } catch (e) {
      debugPrint("Erreur lors du téléchargement des images: $e");
      return [];
    } finally {
      _isUploading = false;
      notifyListeners();
    }
  }
}
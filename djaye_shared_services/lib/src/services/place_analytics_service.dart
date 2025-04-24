import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class PlaceAnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Auth _authService = Auth();
  
  Future<void> recordView(String placeId) async {
    try {
      final User? currentUser = _authService.currentUser;
      if (currentUser == null) return; 
      
      final String userId = currentUser.uid;
      final DocumentReference placeRef = _firestore.collection('lieux').doc(placeId);
      
      
      final DocumentSnapshot placeSnapshot = await placeRef.get();
      
      if (!placeSnapshot.exists) {
        print('Le lieu $placeId n\'existe pas');
        return;
      }
      
      final data = placeSnapshot.data() as Map<String, dynamic>?;
      if (data == null) return;
      
      
      List<String> viewers = [];
      if (data.containsKey('viewers') && data['viewers'] != null) {
        viewers = List<String>.from(data['viewers']);
      }
      
      
      if (!viewers.contains(userId)) {
        
        viewers.add(userId);
        
        
        int views = 1;
        if (data.containsKey('views') && data['views'] != null) {
          views = (data['views'] as int) + 1;
        }
        
        
        await placeRef.update({
          'viewers': viewers,
          'views': views
        });
        
        print('Vue enregistrée pour le lieu $placeId');
      } else {
        print('L\'utilisateur a déjà vu ce lieu');
      }
    } catch (e) {
      print('Erreur lors de l\'enregistrement de la vue: $e');
    }
  }
  
  
  Future<bool> toggleFavorite(String placeId) async {
    try {
      final User? currentUser = _authService.currentUser;
      if (currentUser == null) return false;
      
      final String userId = currentUser.uid;
      final DocumentReference placeRef = _firestore.collection('lieux').doc(placeId);
      
      
      final DocumentSnapshot placeSnapshot = await placeRef.get();
      
      if (!placeSnapshot.exists) {
        print('Le lieu $placeId n\'existe pas');
        return false;
      }
      
      final data = placeSnapshot.data() as Map<String, dynamic>?;
      if (data == null) return false;
      
      
      List<String> followers = [];
      if (data.containsKey('followers') && data['followers'] != null) {
        followers = List<String>.from(data['followers']);
      }
      
      bool isFavorite = false;
      
      
      if (followers.contains(userId)) {
        followers.remove(userId);
        isFavorite = false;
      } else {
        
        followers.add(userId);
        isFavorite = true;
      }
      
      
      await placeRef.update({
        'followers': followers
      });
      
      print('Statut favori mis à jour pour le lieu $placeId: $isFavorite');
      return isFavorite;
    } catch (e) {
      print('Erreur lors de la mise à jour du statut favori: $e');
      return false;
    }
  }
  
  
  Future<bool> isPlaceFavorite(String placeId) async {
    try {
      final User? currentUser = _authService.currentUser;
      if (currentUser == null) return false;
      
      final String userId = currentUser.uid;
      final DocumentSnapshot placeSnapshot = await _firestore.collection('lieux').doc(placeId).get();
      
      if (!placeSnapshot.exists) {
        return false;
      }
      
      final data = placeSnapshot.data() as Map<String, dynamic>?;
      if (data == null) return false;
      
      if (data.containsKey('followers') && data['followers'] != null) {
        final List<String> followers = List<String>.from(data['followers']);
        return followers.contains(userId);
      }
      
      return false;
    } catch (e) {
      print('Erreur lors de la vérification du statut favori: $e');
      return false;
    }
  }
}
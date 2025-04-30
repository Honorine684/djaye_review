import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class FeedbackService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  
  Future<bool> ratePlace(String placeId, double rating, String comment) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      
      final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (!userDoc.exists) return false;
      
      final userData = userDoc.data()!;
      final String userName = userData['pseudo'] ?? 
                             '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();
      final String userPhoto = userData['photo'] ?? '';
      
      
      final existingReviewQuery = await _firestore
          .collection('places_reviews')
          .where('placeId', isEqualTo: placeId)
          .where('userId', isEqualTo: currentUser.uid)
          .limit(1)
          .get();
      
      String reviewId;
      
      if (existingReviewQuery.docs.isNotEmpty) {
        
        reviewId = existingReviewQuery.docs.first.id;
        await _firestore.collection('places_reviews').doc(reviewId).update({
          'rating': rating,
          'comment': comment,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        
        final reviewRef = _firestore.collection('places_reviews').doc();
        reviewId = reviewRef.id;
        
        await reviewRef.set({
          'id': reviewId,
          'placeId': placeId,
          'userId': currentUser.uid,
          'userName': userName,
          'userPhoto': userPhoto,
          'rating': rating,
          'comment': comment,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        
        
        await markPlaceAsVisited(placeId);
      }
      
      
      await _updatePlaceAverageRating(placeId);
      
      return true;
    } catch (e) {
      print('Erreur lors de la notation du lieu: $e');
      return false;
    }
  }
  
  
  Future<bool> rateEvent(String eventId, double rating, String comment) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      
      final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (!userDoc.exists) return false;
      
      final userData = userDoc.data()!;
      final String userName = userData['pseudo'] ?? 
                             '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();
      final String userPhoto = userData['photo'] ?? '';
      
      
      final existingReviewQuery = await _firestore
          .collection('events_reviews')
          .where('eventId', isEqualTo: eventId)
          .where('userId', isEqualTo: currentUser.uid)
          .limit(1)
          .get();
      
      String reviewId;
      
      if (existingReviewQuery.docs.isNotEmpty) {
        
        reviewId = existingReviewQuery.docs.first.id;
        await _firestore.collection('events_reviews').doc(reviewId).update({
          'rating': rating,
          'comment': comment,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        
        final reviewRef = _firestore.collection('events_reviews').doc();
        reviewId = reviewRef.id;
        
        await reviewRef.set({
          'id': reviewId,
          'eventId': eventId,
          'userId': currentUser.uid,
          'userName': userName,
          'userPhoto': userPhoto,
          'rating': rating,
          'comment': comment,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        
        
        await markEventAsAttended(eventId);
      }
      
      
      await _updateEventAverageRating(eventId);
      
      return true;
    } catch (e) {
      print('Erreur lors de la notation de l\'événement: $e');
      return false;
    }
  }
  
  
  Future<List<Map<String, dynamic>>> getPlaceReviews(String placeId) async {
    try {
      final snapshot = await _firestore
          .collection('places_reviews')
          .where('placeId', isEqualTo: placeId)
          .orderBy('createdAt', descending: true)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final Timestamp timestamp = data['createdAt'] ?? Timestamp.now();
        
        return {
          ...data,
          'date': _formatTimestamp(timestamp),
        };
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des avis sur le lieu: $e');
      return [];
    }
  }
  
  
  Future<List<Map<String, dynamic>>> getEventReviews(String eventId) async {
    try {
      final snapshot = await _firestore
          .collection('events_reviews')
          .where('eventId', isEqualTo: eventId)
          .orderBy('createdAt', descending: true)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final Timestamp timestamp = data['createdAt'] ?? Timestamp.now();
        
        return {
          ...data,
          'date': _formatTimestamp(timestamp),
        };
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des avis sur l\'événement: $e');
      return [];
    }
  }
  
  
  Future<bool> hasUserRatedPlace(String placeId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      final querySnapshot = await _firestore
          .collection('places_reviews')
          .where('placeId', isEqualTo: placeId)
          .where('userId', isEqualTo: currentUser.uid)
          .limit(1)
          .get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification si l\'utilisateur a noté le lieu: $e');
      return false;
    }
  }
  
  
  Future<bool> hasUserRatedEvent(String eventId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      final querySnapshot = await _firestore
          .collection('events_reviews')
          .where('eventId', isEqualTo: eventId)
          .where('userId', isEqualTo: currentUser.uid)
          .limit(1)
          .get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification si l\'utilisateur a noté l\'événement: $e');
      return false;
    }
  }
  
  
  Future<bool> markPlaceAsVisited(String placeId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      
      final placeDoc = await _firestore.collection('lieux').doc(placeId).get();
      if (!placeDoc.exists) return false;
      
      final placeData = placeDoc.data()!;
      final String placeName = placeData['nom'] ?? 'Lieu inconnu';
      
      
      final existingVisitQuery = await _firestore
          .collection('user_activities')
          .where('userId', isEqualTo: currentUser.uid)
          .where('placeId', isEqualTo: placeId)
          .where('type', isEqualTo: 'visit')
          .limit(1)
          .get();
      
      if (existingVisitQuery.docs.isEmpty) {
        
        await _firestore.collection('user_activities').add({
          'userId': currentUser.uid,
          'placeId': placeId,
          'placeName': placeName,
          'type': 'visit',
          'timestamp': FieldValue.serverTimestamp(),
          'visible': true,
        });
        
        
        await _firestore.collection('users').doc(currentUser.uid).update({
          'visitedPlaces': FieldValue.increment(1),
        });
      }
      
      return true;
    } catch (e) {
      print('Erreur lors du marquage du lieu comme visité: $e');
      return false;
    }
  }
  
  
  Future<bool> markEventAsAttended(String eventId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      
      final eventDoc = await _firestore.collection('evenements').doc(eventId).get();
      if (!eventDoc.exists) return false;
      
      final eventData = eventDoc.data()!;
      final String eventName = eventData['nom'] ?? 'Événement inconnu';
      
      
      final existingAttendanceQuery = await _firestore
          .collection('user_activities')
          .where('userId', isEqualTo: currentUser.uid)
          .where('eventId', isEqualTo: eventId)
          .where('type', isEqualTo: 'attendance')
          .limit(1)
          .get();
      
      if (existingAttendanceQuery.docs.isEmpty) {
        
        await _firestore.collection('user_activities').add({
          'userId': currentUser.uid,
          'eventId': eventId,
          'eventName': eventName,
          'type': 'attendance',
          'timestamp': FieldValue.serverTimestamp(),
          'visible': true,
        });
        
        
        await _firestore.collection('users').doc(currentUser.uid).update({
          'attendedEvents': FieldValue.increment(1),
        });
      }
      
      return true;
    } catch (e) {
      print('Erreur lors du marquage de l\'événement comme participé: $e');
      return false;
    }
  }
  
  
  Future<bool> hasUserVisitedPlace(String placeId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      final querySnapshot = await _firestore
          .collection('user_activities')
          .where('userId', isEqualTo: currentUser.uid)
          .where('placeId', isEqualTo: placeId)
          .where('type', isEqualTo: 'visit')
          .limit(1)
          .get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification si l\'utilisateur a visité le lieu: $e');
      return false;
    }
  }
  
  
  Future<bool> hasUserAttendedEvent(String eventId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      final querySnapshot = await _firestore
          .collection('user_activities')
          .where('userId', isEqualTo: currentUser.uid)
          .where('eventId', isEqualTo: eventId)
          .where('type', isEqualTo: 'attendance')
          .limit(1)
          .get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification si l\'utilisateur a participé à l\'événement: $e');
      return false;
    }
  }
  
  
  Future<bool> shareWithFriends(String itemId, String itemType, List<String> friendIds, String message) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      
      final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (!userDoc.exists) return false;
      
      final userData = userDoc.data()!;
      final String userName = userData['pseudo'] ?? 
                             '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();
      
      
      String itemName = '';
      String imageUrl = '';
      
      if (itemType == 'place') {
        final placeDoc = await _firestore.collection('lieux').doc(itemId).get();
        if (placeDoc.exists) {
          final placeData = placeDoc.data()!;
          itemName = placeData['nom'] ?? 'Lieu inconnu';
          imageUrl = placeData['photoCouverture'] ?? '';
        }
      } else if (itemType == 'event') {
        final eventDoc = await _firestore.collection('evenements').doc(itemId).get();
        if (eventDoc.exists) {
          final eventData = eventDoc.data()!;
          itemName = eventData['nom'] ?? 'Événement inconnu';
          imageUrl = eventData['photoCouverture'] ?? '';
        }
      }
      
      
      for (String friendId in friendIds) {
        
        String chatRoomId = await _findOrCreateChatRoom(currentUser.uid, friendId);
        
        
        await _firestore.collection('chat_rooms').doc(chatRoomId).collection('messages').add({
          'senderId': currentUser.uid,
          'senderName': userName,
          'receiverId': friendId,
          'type': 'share',
          'shareData': {
            'itemId': itemId,
            'itemType': itemType,
            'itemName': itemName,
            'imageUrl': imageUrl,
          },
          'messageText': message.isNotEmpty ? message : 'Je te partage ceci !',
          'timestamp': FieldValue.serverTimestamp(),
          'readBy': [currentUser.uid],
        });
        
        
        await _firestore.collection('chat_rooms').doc(chatRoomId).update({
          'lastActivity': FieldValue.serverTimestamp(),
          'lastMessage': {
            'senderId': currentUser.uid,
            'text': 'A partagé: $itemName',
            'timestamp': FieldValue.serverTimestamp(),
            'type': 'share',
            'readBy': [currentUser.uid],
          },
        });
        
        
        await _firestore.collection('notifications').add({
          'receiverId': friendId,
          'senderId': currentUser.uid,
          'senderName': userName,
          'title': 'Nouveau partage',
          'body': '$userName vous a partagé : $itemName',
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': itemType == 'place' ? 'share_place' : 'share_event',
          'itemId': itemId,
          'chatRoomId': chatRoomId,
        });
      }
      
      return true;
    } catch (e) {
      print('Erreur lors du partage avec des amis: $e');
      return false;
    }
  }
  
  
  Future<String> _findOrCreateChatRoom(String userId1, String userId2) async {
    try {
      
      final query = await _firestore
          .collection('chat_rooms')
          .where('participants', arrayContains: userId1)
          .get();
      
      for (var doc in query.docs) {
        final List<String> participants = List<String>.from(doc.data()['participants'] ?? []);
        if (participants.contains(userId2)) {
          return doc.id;
        }
      }
      
      
      final docRef = _firestore.collection('chat_rooms').doc();
      
      await docRef.set({
        'participants': [userId1, userId2],
        'participantRoles': {
          userId1: 'user',
          userId2: 'user',
        },
        'createdAt': FieldValue.serverTimestamp(),
        'lastActivity': FieldValue.serverTimestamp(),
        'isGroup': false,
      });
      
      return docRef.id;
    } catch (e) {
      print('Erreur lors de la recherche/création de salle de chat: $e');
      throw e;
    }
  }
  
  
  Future<void> _updatePlaceAverageRating(String placeId) async {
    try {
      final reviewsSnapshot = await _firestore
          .collection('places_reviews')
          .where('placeId', isEqualTo: placeId)
          .get();
      
      if (reviewsSnapshot.docs.isEmpty) return;
      
      double totalRating = 0;
      for (var doc in reviewsSnapshot.docs) {
        totalRating += doc.data()['rating'] ?? 0;
      }
      
      final averageRating = totalRating / reviewsSnapshot.docs.length;
      
      await _firestore.collection('lieux').doc(placeId).update({
        'rating': averageRating,
        'reviewsCount': reviewsSnapshot.docs.length,
      });
    } catch (e) {
      print('Erreur lors de la mise à jour de la note moyenne du lieu: $e');
    }
  }
  
  
  Future<void> _updateEventAverageRating(String eventId) async {
    try {
      final reviewsSnapshot = await _firestore
          .collection('events_reviews')
          .where('eventId', isEqualTo: eventId)
          .get();
      
      if (reviewsSnapshot.docs.isEmpty) return;
      
      double totalRating = 0;
      for (var doc in reviewsSnapshot.docs) {
        totalRating += doc.data()['rating'] ?? 0;
      }
      
      final averageRating = totalRating / reviewsSnapshot.docs.length;
      
      await _firestore.collection('evenements').doc(eventId).update({
        'rating': averageRating,
        'reviewsCount': reviewsSnapshot.docs.length,
      });
    } catch (e) {
      print('Erreur lors de la mise à jour de la note moyenne de l\'événement: $e');
    }
  }
  
  
  String _formatTimestamp(Timestamp timestamp) {
    final date = timestamp.toDate();
    
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays < 1) {
      if (difference.inHours < 1) {
        return 'Il y a ${difference.inMinutes} minutes';
      } else {
        return 'Il y a ${difference.inHours} heures';
      }
    } else if (difference.inDays < 30) {
      return 'Il y a ${difference.inDays} jours';
    } else {
      
      final months = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin',
                      'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    }
  }
}
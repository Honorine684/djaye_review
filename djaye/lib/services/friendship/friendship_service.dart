import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/services/notifications/notification_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FriendshipService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Envoyer une demande d'amitié
  Future<String?> sendFriendRequest(String receiverId) async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return null;

      // Vérifier si une demande existe déjà
      final existingRequests = await _firestore
          .collection('friendships')
          .where('senderId', isEqualTo: currentUserId)
          .where('recipientId', isEqualTo: receiverId)
          .where('status', isEqualTo: 'pending')
          .get();

      if (existingRequests.docs.isNotEmpty) {
        return existingRequests.docs.first.id;
      }

      // Créer une liste d'utilisateurs triée alphabétiquement
      List<String> users = [currentUserId, receiverId]..sort();

      // Créer la demande d'ami
      final docRef = await _firestore.collection('friendships').add({
        'senderId': currentUserId,
        'recipientId': receiverId,
        'status': 'pending',
        'users': users,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Récupérer les infos de l'utilisateur courant
      final userDoc = await _firestore.collection('users').doc(currentUserId).get();
      String senderName = 'Utilisateur';
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        senderName = userData['pseudo'] ?? 
                    '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();
      }

      // Envoyer une notification
      final notificationService = await NotificationService.initialize();
      await notificationService.sendNotification(
        receiverId: receiverId,
        title: 'Nouvelle demande d\'ami',
        body: '$senderName souhaite vous ajouter comme ami',
        type: NotificationType.friend_request,
        friendshipId: docRef.id,
      );

      return docRef.id;
    } catch (e) {
      print('Erreur lors de l\'envoi de la demande d\'ami: $e');
      return null;
    }
  }

  // Accepter une demande d'amitié
  Future<bool> acceptFriendRequest(String friendshipId) async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return false;

      // Récupérer la demande d'amitié
      final docRef = _firestore.collection('friendships').doc(friendshipId);
      final doc = await docRef.get();
      
      if (!doc.exists) return false;
      
      final data = doc.data()!;
      if (data['recipientId'] != currentUserId) return false;
      
      // Mettre à jour le statut
      await docRef.update({
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      // Notifier l'expéditeur que sa demande a été acceptée
      final senderId = data['senderId'];
      
      // Récupérer les infos de l'utilisateur courant
      final userDoc = await _firestore.collection('users').doc(currentUserId).get();
      String recipientName = 'Utilisateur';
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        recipientName = userData['pseudo'] ?? 
                        '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();
      }

      // Envoyer une notification à l'expéditeur
      final notificationService = await NotificationService.initialize();
      await notificationService.sendNotification(
        receiverId: senderId,
        title: 'Demande d\'ami acceptée',
        body: '$recipientName a accepté votre demande d\'ami',
        type: NotificationType.system,
      );

      return true;
    } catch (e) {
      print('Erreur lors de l\'acceptation de la demande d\'ami: $e');
      return false;
    }
  }

  // Rejeter une demande d'amitié
  Future<bool> rejectFriendRequest(String friendshipId) async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return false;

      // Récupérer la demande d'amitié
      final docRef = _firestore.collection('friendships').doc(friendshipId);
      final doc = await docRef.get();
      
      if (!doc.exists) return false;
      
      final data = doc.data()!;
      if (data['recipientId'] != currentUserId) return false;
      
      // Supprimer la demande
      await docRef.delete();

      return true;
    } catch (e) {
      print('Erreur lors du rejet de la demande d\'ami: $e');
      return false;
    }
  }

  // Obtenir toutes les demandes d'amitié reçues
  Future<List<Map<String, dynamic>>> getReceivedFriendRequests() async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return [];

      final querySnapshot = await _firestore
          .collection('friendships')
          .where('recipientId', isEqualTo: currentUserId)
          .where('status', isEqualTo: 'pending')
          .orderBy('timestamp', descending: true)
          .get();
          
      List<Map<String, dynamic>> requests = [];
      
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final senderId = data['senderId'];
        
        // Récupérer les données de l'expéditeur
        final senderDoc = await _firestore.collection('users').doc(senderId).get();
        
        if (senderDoc.exists) {
          final senderData = senderDoc.data()!;
          
          requests.add({
            'id': doc.id,
            'userId': senderId,
            'name': senderData['pseudo'] ?? '${senderData['prenom']} ${senderData['nom']}',
            'photo': senderData['photo'] ?? '',
            'timestamp': data['timestamp'],
          });
        }
      }
      
      return requests;
    } catch (e) {
      print('Erreur lors du chargement des demandes reçues: $e');
      return [];
    }
  }

  // Méthode pour vérifier si un utilisateur est un ami
  Future<bool> isFriend(String userId) async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return false;

      // Créer une liste triée pour la requête
      List<String> users = [currentUserId, userId]..sort();
      
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('users', isEqualTo: users)
          .where('status', isEqualTo: 'accepted')
          .limit(1)
          .get();
          
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification d\'ami: $e');
      return false;
    }
  }

  // Méthode pour vérifier le statut d'une demande d'amitié
  Future<String> getFriendshipStatus(String userId) async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return 'none';

      // Vérifier si une demande existe déjà entre les deux utilisateurs
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('users', arrayContainsAny: [currentUserId, userId])
          .get();
          
      String status = 'none'; // Par défaut, aucune relation
      
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final List<String> users = List<String>.from(data['users']);
        
        // Si les deux utilisateurs sont dans la liste des utilisateurs
        if (users.contains(currentUserId) && users.contains(userId)) {
          if (data['status'] == 'accepted') {
            status = 'friends';
          } else if (data['status'] == 'pending') {
            // Vérifier qui a envoyé la demande
            if (data['senderId'] == currentUserId) {
              status = 'sent';
            } else {
              status = 'received';
            }
          }
          break;
        }
      }
      
      return status;
    } catch (e) {
      print('Erreur lors de la vérification du statut d\'amitié: $e');
      return 'none';
    }
  }
}
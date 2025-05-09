import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/services/notifications/notification_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MessageNotificationHandler {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final NotificationService _notificationService;

  MessageNotificationHandler._internal(
    this._firestore, 
    this._auth, 
    this._notificationService
  );

  static Future<MessageNotificationHandler> initialize() async {
    final notificationService = await NotificationService.initialize();
    return MessageNotificationHandler._internal(
      FirebaseFirestore.instance,
      FirebaseAuth.instance,
      notificationService,
    );
  }

  /// Vérifie si l'utilisateur est en ligne avant d'envoyer une notification
  Future<bool> _isUserOnline(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return false;
      
      final userData = userDoc.data()!;
      return userData['isOnline'] == true;
    } catch (e) {
      print('Erreur lors de la vérification du statut en ligne: $e');
      return false; // Par défaut, considérer l'utilisateur hors ligne en cas d'erreur
    }
  }

  /// Envoie une notification pour un nouveau message si nécessaire
  Future<void> sendMessageNotificationIfNeeded({
    required String chatRoomId,
    required String receiverId,
    required String messageText,
    String? contentType = 'text',
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return;
      
      // Ne pas envoyer de notification si l'utilisateur est en ligne
      final isOnline = await _isUserOnline(receiverId);
      if (isOnline) return;
      
      // Obtenir les informations sur l'expéditeur
      final senderDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (!senderDoc.exists) return;
      
      final senderData = senderDoc.data()!;
      final String senderName = senderData['pseudo'] ?? 
                          '${senderData['prenom'] ?? ''} ${senderData['nom'] ?? ''}'.trim();
      
      // Formater le corps de la notification en fonction du type de contenu
      String notificationBody;
      if (contentType == 'text') {
        // Limiter la longueur du message pour éviter des notifications trop longues
        notificationBody = messageText.length > 100 
            ? '${messageText.substring(0, 97)}...' 
            : messageText;
      } else if (contentType == 'share') {
        notificationBody = 'Vous a partagé un contenu';
      } else if (contentType == 'image') {
        notificationBody = 'Vous a envoyé une image';
      } else if (contentType == 'voice') {
        notificationBody = 'Vous a envoyé un message vocal';
      } else {
        notificationBody = 'Vous a envoyé un message';
      }
      
      // Envoyer la notification
      await _notificationService.sendNotification(
        receiverId: receiverId,
        title: senderName,
        body: notificationBody,
        type: NotificationType.message,
        messageId: chatRoomId,
      );
      
      print('Notification de message envoyée à $receiverId');
    } catch (e) {
      print('Erreur lors de l\'envoi de la notification de message: $e');
    }
  }
  
  /// Vérifie si le destinataire a lu les messages récents
  Future<bool> hasUnreadMessages(String chatRoomId, String receiverId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;
      
      // Vérifier les messages non lus envoyés par l'utilisateur actuel
      final querySnapshot = await _firestore
          .collection('chat_rooms')
          .doc(chatRoomId)
          .collection('messages')
          .where('senderId', isEqualTo: currentUser.uid)
          .where('readBy', arrayContains: receiverId, isEqualTo: false)
          .limit(1)
          .get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification des messages non lus: $e');
      return false;
    }
  }
  
  /// Envoyer une notification de rappel pour les messages non lus (peut être utilisé à intervalles réguliers)
  Future<void> sendUnreadMessagesReminder(String chatRoomId, String receiverId) async {
    try {
      // Vérifier si l'utilisateur a des messages non lus
      final hasUnread = await hasUnreadMessages(chatRoomId, receiverId);
      if (!hasUnread) return;
      
      // Vérifier si l'utilisateur est en ligne
      final isOnline = await _isUserOnline(receiverId);
      if (isOnline) return;
      
      final currentUser = _auth.currentUser;
      if (currentUser == null) return;
      
      final senderDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (!senderDoc.exists) return;
      
      final senderData = senderDoc.data()!;
      final String senderName = senderData['pseudo'] ?? 
                          '${senderData['prenom'] ?? ''} ${senderData['nom'] ?? ''}'.trim();
      
      // Envoyer la notification de rappel
      await _notificationService.sendNotification(
        receiverId: receiverId,
        title: 'Messages non lus',
        body: 'Vous avez des messages non lus de $senderName',
        type: NotificationType.message,
        messageId: chatRoomId,
      );
    } catch (e) {
      print('Erreur lors de l\'envoi du rappel de messages non lus: $e');
    }
  }
}
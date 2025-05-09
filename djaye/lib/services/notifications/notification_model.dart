import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/services/notifications/push_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum NotificationType { message, event, system, alert, friend_request,engagement, }

class NotificationModel {
  final String id;
  final String? senderId;
  final String receiverId;
  final String title;
  final String body;
  final String? lieuId;
  final String? eventId;
  final String? friendshipId;
  final String? messageId;
  final NotificationType type;
  final Timestamp timestamp;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.title,
    required this.body,
    required this.type,
    this.lieuId,
    this.eventId,
    this.friendshipId,
    this.messageId,
    required this.timestamp,
    this.isRead = false,

  });

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'title': title,
      'body': body,
      'lieuId': lieuId,
      'eventId': eventId,
      'friendshipId': friendshipId,
      'messageId':messageId,
      'type': type.name,
      'timestamp': timestamp,
      'isRead': isRead,
    };
  }

  factory NotificationModel.fromMap(String id, Map<String, dynamic> map) {
    return NotificationModel(
      id: id,
      senderId: map['senderId'] as String?,
      receiverId: map['receiverId'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      type: NotificationType.values.firstWhere(
        (e) => e.name == (map['type'] ?? 'system'),
        orElse: () => NotificationType.system,
      ),
      lieuId: map['lieuId'] as String?,
      eventId: map['eventId'] as String?,
      friendshipId: map['friendshipId'] as String?,
      messageId: map['messageId'] as String?,
      timestamp: map['timestamp'] as Timestamp? ?? Timestamp.now(),
      isRead: map['isRead'] as bool? ?? false,
    );
  }
}

class NotificationService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final PushNotification _pushNotification;

  NotificationService._internal(
    this._firestore, 
    this._auth,
    this._pushNotification
  );

  static Future<NotificationService> initialize() async {
    final pushNotification = await PushNotification.initialize();
    return NotificationService._internal(
      FirebaseFirestore.instance,
      FirebaseAuth.instance,
      pushNotification,
    );
  }

  Future<void> sendNotification({
    required String receiverId,
    required String title,
    required String body,
    required NotificationType type,
    String? lieuId,
    String? eventId,
    String? friendshipId,
    String? messageId
  }) async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) throw Exception('Utilisateur non authentifié');

      final notificationRef = _firestore.collection('notifications').doc();
      
      final notification = NotificationModel(
        id: notificationRef.id,
        senderId: currentUserId,
        receiverId: receiverId,
        title: title,
        body: body,
        type: type,
        lieuId: lieuId,
        eventId: eventId,
        friendshipId: friendshipId,
        messageId: messageId,
        timestamp: Timestamp.now(),
      );

      await Future.wait([
        notificationRef.set(notification.toMap()),
        _pushNotification.sendNotificationWithPayload(
          receiverId: receiverId,
          title: title,
          body: body,
          payload: {
            "notificationId": notificationRef.id,
            "type": type.name,
            "lieuId": lieuId ?? "",
            "eventId": eventId ?? "",
            "friendshipId": friendshipId ?? "",
            "messageId": messageId ?? ""
          },
        ),
      ]);

      print('Notification envoyée avec succès');
    } catch (e, stack) {
      print('Erreur lors de l\'envoi de la notification: $e');
      print(stack.toString());
      rethrow;
    }
  }

  Future<List<NotificationModel>> getUserNotifications(String userId) async {
    final snapshot = await _firestore
        .collection('notifications')
        .where('receiverId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => NotificationModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> deleteNotification(String notificationId) async {
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .delete();
  }
}
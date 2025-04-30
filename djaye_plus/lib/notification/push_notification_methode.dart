import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/notification/notification_model.dart';

class PushNotificationMethode {
  Future<void> envoyerNotificationCreationLieu(String lieuId, String lieuNom, String userId) async {
    String adminId = await obtenirIdAdmin(); 

    final notificationService = await NotificationService.initialize();
    
    await notificationService.sendNotification(
      receiverId: adminId,
      title: "Nouveau lieu créé",
      body: "Un nouveau lieu '$lieuNom' a été créé et attend votre approbation",
      type: NotificationType.system,
      lieuId: lieuId,
    );
  }

  Future<void> envoyerNotificationCreationEvent(String eventId, String eventNom, String lieuId) async {
    String adminId = await obtenirIdAdmin();
    
    final notificationService = await NotificationService.initialize();
    
    await notificationService.sendNotification(
      receiverId: adminId,
      title: "Nouvel événement créé",
      body: "Un nouvel événement '$eventNom' a été créé et attend votre approbation",
      type: NotificationType.event,
      eventId: eventId,
    );

    await envoyerNotificationAuxFollowers(lieuId, eventId, eventNom);
  }

  Future<void> envoyerNotificationAuxFollowers(String lieuId, String eventId, String eventNom) async {
    final lieuDoc = await FirebaseFirestore.instance.collection('lieux').doc(lieuId).get();
    
    if (lieuDoc.exists) {
      final lieuData = lieuDoc.data() as Map<String, dynamic>;
      final followers = lieuData['followers'] as List<dynamic>? ?? [];

      final notificationService = await NotificationService.initialize();
      
      for (var followerId in followers) {
        await notificationService.sendNotification(
          receiverId: followerId.toString(),
          title: "Nouvel événement dans un lieu que vous suivez",
          body: "Un nouvel événement '$eventNom' a été ajouté à ${lieuData['lieuNom']}",
          type: NotificationType.event,
          eventId: eventId,
          lieuId: lieuId,
        );
      }
    }
  }

  Future<String> obtenirIdAdmin() async {
    final adminUsers = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'admin')
        .limit(1)
        .get();
    
    if (adminUsers.docs.isNotEmpty) {
      return adminUsers.docs.first.id;
    }
    
    throw Exception("Aucun administrateur trouvé");
  }
}
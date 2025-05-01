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
          body: "Un nouvel événement '$eventNom' a été ajouté à ${lieuData['nom']}",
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
  Future<void> notifierFollowersDeLaCategorie({
  required String nouveauLieuId,
  required String nouveauLieuNom,
  required String categorieId,
  required String categorieNom,
}) async {
  try {
    final usersSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'client')
        .get();

    final notificationService = await NotificationService.initialize();
    FirebaseFirestore.instance.batch();

    for (var userDoc in usersSnapshot.docs) {
      final userId = userDoc.id;
      
      final lieuSuiviQuery = await FirebaseFirestore.instance
          .collection('lieux')
          .where('categorieId', isEqualTo: categorieId)
          .where('followers', arrayContains: userId)
          .limit(1)
          .get();

      if (lieuSuiviQuery.docs.isNotEmpty) {
        await notificationService.sendNotification(
          receiverId: userId,
          title: "Nouveau lieu recommandé",
          body: "Le lieu '$nouveauLieuNom' ($categorieNom) rejoint vos catégories suivies !",
          type: NotificationType.system,
          lieuId: nouveauLieuId,
        );
      }
    }

   /* final adminId = await obtenirIdAdmin();
    await notificationService.sendNotification(
      receiverId: adminId,
      title: "Nouveau lieu créé",
      body: "Le lieu '$nouveauLieuNom' attend validation",
      type: NotificationType.system,
      lieuId: nouveauLieuId,
    );*/

  } catch (e) {
    print("Erreur dans notifierFollowersDeLaCategorie: $e");
    rethrow;
  }
}
}
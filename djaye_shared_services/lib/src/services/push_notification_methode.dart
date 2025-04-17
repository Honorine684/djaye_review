import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_shared_services/src/models/notification_model.dart';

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

Future<void> envoyerNotificationCreationEvent(String eventId, String eventNom, String userId) async {
  String adminId = await obtenirIdAdmin(); 
  
  final notificationService = await NotificationService.initialize();
  
  await notificationService.sendNotification(
    receiverId: adminId,
    title: "Nouvel événement créé",
    body: "Un nouvel événement '$eventNom' a été créé et attend votre approbation",
    type: NotificationType.event,
    eventId: eventId,
  );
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
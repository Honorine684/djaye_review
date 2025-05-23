import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/notifications/notification_model.dart';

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

Future<void> envoyerNotificationNouvellePromo({
  required String promoId,
  required String promoTitre,
  required String promoDescription,
  String? lieuId,
  String? eventId,
  String? lieuNom,
  String? eventNom,
}) async {
  try {
    print("=== ENVOI NOTIFICATION PROMO ===");
    print("PromoID: $promoId, Titre: $promoTitre");
    print("LieuID: $lieuId, EventID: $eventId");
    
    // Récupérer tous les utilisateurs clients
    final clientsSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'client')
        .get();
    
    print("Nombre de clients trouvés: ${clientsSnapshot.docs.length}");
    
    if (clientsSnapshot.docs.isEmpty) {
      print("Aucun client trouvé pour envoyer les notifications");
      return;
    }
    
    final notificationService = await NotificationService.initialize();
    int notificationsEnvoyees = 0;
    
    String notificationTitle;
    String notificationBody;
    
    // Déterminer le type de promotion (lieu ou événement)
    if (lieuId != null && lieuNom != null) {
      // Promotion sur un lieu
      notificationTitle = "🎉 Nouvelle promotion disponible !";
      notificationBody = "Une promotion '$promoTitre' est maintenant disponible au lieu '$lieuNom'";
      
      // Envoyer aux followers du lieu
      await envoyerNotificationPromoAuxFollowersLieu(
        lieuId: lieuId,
        promoId: promoId,
        promoTitre: promoTitre,
        lieuNom: lieuNom,
        notificationService: notificationService,
      );
    } else if (eventId != null && eventNom != null) {
      // Promotion sur un événement
      notificationTitle = "🎉 Promotion spéciale événement !";
      notificationBody = "Une promotion '$promoTitre' est disponible pour l'événement '$eventNom'";
      
      // Envoyer aux followers de l'événement (via le lieu associé)
      await envoyerNotificationPromoAuxFollowersEvent(
        eventId: eventId,
        promoId: promoId,
        promoTitre: promoTitre,
        eventNom: eventNom,
        notificationService: notificationService,
      );
    } else {
      // Promotion générale - envoyer à tous les clients
      notificationTitle = "🎉 Nouvelle promotion générale !";
      notificationBody = "Une nouvelle promotion '$promoTitre' est maintenant disponible !";
      
      for (var clientDoc in clientsSnapshot.docs) {
        final clientId = clientDoc.id;
        
        try {
          await notificationService.sendNotification(
            receiverId: clientId,
            title: notificationTitle,
            body: notificationBody,
            type: NotificationType.promotion, 
          );
          notificationsEnvoyees++;
        } catch (e) {
          print("Erreur envoi notification au client $clientId: $e");
        }
      }
    }
    
    print("Notifications promo envoyées avec succès à $notificationsEnvoyees clients");
    
  } catch (e) {
    print("Erreur lors de l'envoi des notifications promo: $e");
    rethrow;
  }
}

// Méthode auxiliaire pour envoyer aux followers d'un lieu
Future<void> envoyerNotificationPromoAuxFollowersLieu({
  required String lieuId,
  required String promoId,
  required String promoTitre,
  required String lieuNom,
  required NotificationService notificationService,
}) async {
  try {
    final lieuDoc = await FirebaseFirestore.instance
        .collection('lieux')
        .doc(lieuId)
        .get();
    
    if (lieuDoc.exists) {
      final lieuData = lieuDoc.data() as Map<String, dynamic>;
      final followers = lieuData['followers'] as List<dynamic>? ?? [];
      
      print("Envoi notification promo à ${followers.length} followers du lieu $lieuNom");
      
      for (var followerId in followers) {
        await notificationService.sendNotification(
          receiverId: followerId.toString(),
          title: "🎉 Promotion dans un lieu que vous suivez !",
          body: "Une promotion '$promoTitre' est disponible au lieu '$lieuNom'",
          type: NotificationType.lieu, // Ou un nouveau type NotificationType.promo
          lieuId: lieuId,
        );
      }
    }
  } catch (e) {
    print("Erreur envoi notification promo followers lieu: $e");
  }
}

// Méthode auxiliaire pour envoyer aux followers d'un événement
Future<void> envoyerNotificationPromoAuxFollowersEvent({
  required String eventId,
  required String promoId,
  required String promoTitre,
  required String eventNom,
  required NotificationService notificationService,
}) async {
  try {
    // Récupérer l'événement pour obtenir le lieu associé
    final eventDoc = await FirebaseFirestore.instance
        .collection('evenements')
        .doc(eventId)
        .get();
    
    if (eventDoc.exists) {
      final eventData = eventDoc.data() as Map<String, dynamic>;
      final lieuId = eventData['lieuId'] as String?;
      
      if (lieuId != null) {
        final lieuDoc = await FirebaseFirestore.instance
            .collection('lieux')
            .doc(lieuId)
            .get();
        
        if (lieuDoc.exists) {
          final lieuData = lieuDoc.data() as Map<String, dynamic>;
          final followers = lieuData['followers'] as List<dynamic>? ?? [];
          
          print("Envoi notification promo événement à ${followers.length} followers");
          
          for (var followerId in followers) {
            await notificationService.sendNotification(
              receiverId: followerId.toString(),
              title: "🎉 Promotion sur un événement que vous suivez !",
              body: "Une promotion '$promoTitre' est disponible pour l'événement '$eventNom'",
              type: NotificationType.promotion, 
              eventId: eventId,
              lieuId: lieuId,
            );
          }
        }
      }
    }
  } catch (e) {
    print("Erreur envoi notification promo followers événement: $e");
  }
}

Future<void> envoyerNotificationPromoCiblee({
  required String promoId,
  required String promoTitre,
  required String promoDescription,
  required List<String> userIds, 
  String? lieuId,
  String? eventId,
}) async {
  try {
    print("=== ENVOI NOTIFICATION PROMO CIBLEE ===");
    print("Envoi à ${userIds.length} utilisateurs spécifiques");
    
    final notificationService = await NotificationService.initialize();
    int notificationsEnvoyees = 0;
    
    for (String userId in userIds) {
      try {
        // Vérifier que l'utilisateur existe et est un client
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        
        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          if (userData['role'] == 'client') {
            await notificationService.sendNotification(
              receiverId: userId,
              title: "🎯 Promotion spéciale pour vous !",
              body: "Une promotion '$promoTitre' vous est dédiée !",
              type: NotificationType.system,
              lieuId: lieuId,
              eventId: eventId,
            );
            notificationsEnvoyees++;
          }
        }
      } catch (e) {
        print("Erreur envoi notification ciblée à $userId: $e");
      }
    }
    
    print("Notifications promo ciblées envoyées à $notificationsEnvoyees utilisateurs");
    
  } catch (e) {
    print("Erreur lors de l'envoi des notifications promo ciblées: $e");
    rethrow;
  }
}
}
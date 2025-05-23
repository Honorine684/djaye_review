import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/notification/notification_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PushNotificationMethode {
 /* Future<void> envoyerNotificationCreationLieu(String lieuId, String lieuNom, String userId) async {
    try {
      String adminId = await obtenirIdAdmin(); 

      final notificationService = await NotificationService.initialize();
      
      await notificationService.sendNotification(
        receiverId: adminId,
        title: "Nouveau lieu créé",
        body: "Un nouveau lieu '$lieuNom' a été créé et attend votre approbation",
        type: NotificationType.lieu, // Assurez-vous que ce type correspond bien
        lieuId: lieuId,
      );
      
      print("Notification lieu envoyée à l'admin $adminId pour le lieu $lieuId");
    } catch (e) {
      print("Erreur lors de l'envoi de la notification lieu: $e");
    }
  }*/

  Future<void> envoyerNotificationCreationEvent(String eventId, String eventNom, String lieuId) async {
    try {
      String adminId = await obtenirIdAdmin();
      
      final notificationService = await NotificationService.initialize();
      
      await notificationService.sendNotification(
        receiverId: adminId,
        title: "Nouvel événement créé",
        body: "Un nouvel événement '$eventNom' a été créé et attend votre approbation",
        type: NotificationType.event,
        eventId: eventId,
      );
      
      print("Notification événement envoyée à l'admin $adminId pour l'événement $eventId");

      await envoyerNotificationAuxFollowers(lieuId, eventId, eventNom);
    } catch (e) {
      print("Erreur lors de l'envoi de la notification événement: $e");
    }
  }

  Future<void> envoyerNotificationAuxFollowers(String lieuId, String eventId, String eventNom) async {
    try {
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
        
        print("Notifications envoyées à ${followers.length} followers pour l'événement $eventId");
      }
    } catch (e) {
      print("Erreur lors de l'envoi des notifications aux followers: $e");
    }
  }

Future<String> obtenirIdAdmin() async {
    try {
      final adminUsers = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get(); 
      
      print("Recherche d'admin - Nombre trouvé: ${adminUsers.docs.length}");
      
      if (adminUsers.docs.isNotEmpty) {
        String adminId = adminUsers.docs.first.id;
        final adminData = adminUsers.docs.first.data();
        print("Admin sélectionné: $adminId, données: $adminData");
        return adminId;
      }
      
      throw Exception("Aucun administrateur trouvé");
    } catch (e) {
      print("Erreur lors de la recherche d'admin: $e");
      rethrow;
    }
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

      for (var userDoc in usersSnapshot.docs) {
        final userId = userDoc.id;
        
        final lieuSuiviQuery = await FirebaseFirestore.instance
            .collection('lieux')
            .where('categorieId', isEqualTo: categorieId)
            .where('followers', arrayContains: userId)
            .limit(1)
            .get();

        if (lieuSuiviQuery.docs.isNotEmpty) {
          // Utilisez NotificationType.lieu au lieu de system pour que ça apparaisse dans la page admin
          await notificationService.sendNotification(
            receiverId: userId,
            title: "Nouveau lieu recommandé",
            body: "Le lieu '$nouveauLieuNom' ($categorieNom) rejoint vos catégories suivies !",
            type: NotificationType.lieu, // Changé de system à lieu
            lieuId: nouveauLieuId,
          );
        }
      }

    } catch (e) {
      print("Erreur dans notifierFollowersDeLaCategorie: $e");
      rethrow;
    }
  }
  Future<void> debugNotifications() async {
    try {
      // 1. Vérifier l'utilisateur connecté
      final currentUser = FirebaseAuth.instance.currentUser;
      print("=== DEBUG NOTIFICATIONS ===");
      print("Utilisateur connecté: ${currentUser?.uid}");
      print("Email: ${currentUser?.email}");
      
      // 2. Vérifier les admins dans la base
      final adminUsers = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();
      
      print("Nombre d'admins trouvés: ${adminUsers.docs.length}");
      for (var admin in adminUsers.docs) {
        print("Admin ID: ${admin.id}, Data: ${admin.data()}");
      }
      
      // 3. Vérifier toutes les notifications pour l'utilisateur connecté
      if (currentUser != null) {
        final notifications = await FirebaseFirestore.instance
            .collection('notifications')
            .where('receiverId', isEqualTo: currentUser.uid)
            .get();
        
        print("Nombre de notifications pour ${currentUser.uid}: ${notifications.docs.length}");
        for (var notif in notifications.docs) {
          final data = notif.data();
          print("Notification: ${notif.id} - Type: ${data['type']} - Title: ${data['title']}");
        }
      }
      
      // 4. Vérifier toutes les notifications récentes (dernières 24h)
      final yesterday = DateTime.now().subtract(Duration(days: 1));
      final recentNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('timestamp', isGreaterThan: Timestamp.fromDate(yesterday))
          .get();
      
      print("Notifications récentes (24h): ${recentNotifications.docs.length}");
      for (var notif in recentNotifications.docs) {
        final data = notif.data();
        print("Notification récente: ReceiverID: ${data['receiverId']}, Type: ${data['type']}, Title: ${data['title']}");
      }
      
    } catch (e) {
      print("Erreur debug: $e");
    }
  }
  Future<void> envoyerNotificationCreationLieu(String lieuId, String lieuNom, String userId) async {
    try {
      print("=== ENVOI NOTIFICATION LIEU ===");
      print("LieuID: $lieuId, LieuNom: $lieuNom, UserID: $userId");
      
      String adminId = await obtenirIdAdmin(); 
      print("Admin ID trouvé: $adminId");
      
      // Vérifier que l'admin existe bien
      final adminDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(adminId)
          .get();
      
      if (!adminDoc.exists) {
        throw Exception("L'admin avec l'ID $adminId n'existe pas");
      }
      
      print("Admin vérifié, données: ${adminDoc.data()}");

      final notificationService = await NotificationService.initialize();
      
      await notificationService.sendNotification(
        receiverId: adminId,
        title: "Nouveau lieu créé",
        body: "Un nouveau lieu '$lieuNom' a été créé et attend votre approbation",
        type: NotificationType.lieu,
        lieuId: lieuId,
      );
      
      print("Notification lieu envoyée avec succès à l'admin $adminId");
      
      // Vérifier que la notification a bien été créée
      await Future.delayed(Duration(seconds: 2)); // Attendre un peu
      
      final notifCheck = await FirebaseFirestore.instance
          .collection('notifications')
          .where('receiverId', isEqualTo: adminId)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();
      
      if (notifCheck.docs.isNotEmpty) {
        final lastNotif = notifCheck.docs.first.data();
        print("Dernière notification créée: $lastNotif");
      } else {
        print("ERREUR: Aucune notification trouvée après envoi!");
      }
      
    } catch (e) {
      print("Erreur lors de l'envoi de la notification lieu: $e");
      rethrow;
    }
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
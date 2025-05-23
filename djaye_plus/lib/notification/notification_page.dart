import 'package:djaye_plus/notification/push_notification_methode.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:djaye_plus/providers/theme_provider.dart';
import 'package:djaye_plus/notification/notification_model.dart';


class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  _NotificationsPageState createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  Map<String, dynamic> _getNotificationStyle(String type, BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDarkMode = themeProvider.isDarkMode;

    switch (type) {
      case 'lieu':
        return {
          'icon': Icons.place_outlined,
          'color': isDarkMode ? const Color(0xFF6C9EFF) : Colors.blue[700],
          'bgColor': isDarkMode ? const Color(0xFF1E2B3D) : Colors.blue[50],
        };
      case 'event':
        return {
          'icon': Icons.event_outlined,
          'color': isDarkMode ? const Color(0xFFBB86FC) : Colors.purple[700],
          'bgColor': isDarkMode ? const Color(0xFF2D2439) : Colors.purple[50],
        };
      default:
        return {
          'icon': Icons.notifications_outlined,
          'color': isDarkMode ? Colors.grey[300] : Colors.grey[700],
          'bgColor': isDarkMode ? const Color(0xFF272235) : Colors.grey[100],
        };
    }
  }

  String _formatRelativeTime(Timestamp timestamp) {
    DateTime notificationTime = timestamp.toDate();
    DateTime now = DateTime.now();
    Duration difference = now.difference(notificationTime);

    if (difference.inHours < 24) {
      return 'Aujourd\'hui';
    } else if (difference.inHours < 48) {
      return 'Hier';
    } else {
      return 'Il y a ${difference.inDays} jours';
    }
  }

  Future<void> _approveEvent(Map<String, dynamic> notificationData, String notificationId, BuildContext context) async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      final currentUserName = FirebaseAuth.instance.currentUser?.displayName ?? "Admin";

      if (currentUserId == null) {
        throw Exception("Utilisateur non connecté");
      }

      final eventId = notificationData['eventId']?.toString();
      if (eventId == null || eventId.isEmpty) {
        throw Exception("ID d'événement invalide");
      }

      final eventDoc = await FirebaseFirestore.instance
          .collection('evenements')
          .doc(eventId)
          .get();

      if (!eventDoc.exists) {
        throw Exception("L'événement n'existe pas");
      }

      final eventData = eventDoc.data() ?? {};
      final creatorId = eventData['partenaireId']?.toString();
      final eventNom = eventData['nom']?.toString() ?? "événement";

      if (creatorId == null || creatorId.isEmpty) {
        throw Exception("Créateur de l'événement non spécifié");
      }

      await FirebaseFirestore.instance
          .collection('evenements')
          .doc(eventId)
          .update({
        'visibilite': true,
        'adminId': currentUserId,
        'adminNom': currentUserName,
        'dateApprobation': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});

      final notificationService = await NotificationService.initialize();
      await notificationService.sendNotification(
        receiverId: creatorId,
        title: "Votre événement a été approuvé",
        body: "Félicitations! Votre événement '$eventNom' a été approuvé.",
        type: NotificationType.event,
        eventId: eventId,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Événement approuvé avec succès !"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e, stackTrace) {
      print("Erreur lors de l'approbation: $e");
      print("Stack trace: $stackTrace");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _approvePlace(Map<String, dynamic> notificationData, String notificationId, BuildContext context) async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      final currentUserName = FirebaseAuth.instance.currentUser?.displayName ?? "Admin";

      if (currentUserId == null) {
        throw Exception("Utilisateur non connecté");
      }

      final lieuId = notificationData['lieuId']?.toString();
      if (lieuId == null || lieuId.isEmpty) {
        throw Exception("ID de lieu invalide");
      }

      final lieuDoc = await FirebaseFirestore.instance
          .collection('lieux')
          .doc(lieuId)
          .get();

      if (!lieuDoc.exists) {
        throw Exception("Le lieu n'existe pas");
      }

      final lieuData = lieuDoc.data() ?? {};
      final creatorId = lieuData['partenaireId']?.toString();
      final lieuNom = lieuData['nom']?.toString() ?? "lieu";

      if (creatorId == null || creatorId.isEmpty) {
        throw Exception("Créateur du lieu non spécifié");
      }

      await FirebaseFirestore.instance
          .collection('lieux')
          .doc(lieuId)
          .update({
        'visibilite': true,
        'adminId': currentUserId,
        'adminNom': currentUserName,
        'dateApprobation': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});

      final notificationService = await NotificationService.initialize();
      await notificationService.sendNotification(
        receiverId: creatorId,
        title: "Votre lieu a été approuvé",
        body: "Félicitations! Votre lieu '$lieuNom' a été approuvé.",
        type: NotificationType.system,
        lieuId: lieuId,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Lieu approuvé avec succès !"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e, stackTrace) {
      print("Erreur lors de l'approbation: $e");
      print("Stack trace: $stackTrace");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = themeProvider.getTheme();
    final isDarkMode = themeProvider.isDarkMode;
    
    // Debug: Afficher l'ID de l'utilisateur connecté
    final currentUser = FirebaseAuth.instance.currentUser;
    print("Page Notifications - Utilisateur connecté: ${currentUser?.uid}");

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Notifications',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        actions: [
          // Bouton debug temporaire
          IconButton(
            icon: Icon(Icons.bug_report, color: theme.colorScheme.onSurface),
            onPressed: () async {
              // Debug method call
              final pushNotif = PushNotificationMethode();
              await pushNotif.debugNotifications();
            },
          ),
          IconButton(
            icon: Icon(Icons.more_vert, color: theme.colorScheme.onSurface),
            onPressed: () {
              // Options supplémentaires
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseAuth.instance.currentUser == null
            ? null
            : FirebaseFirestore.instance
                .collection('notifications')
                .where('receiverId',
                    isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                .where('type', whereNotIn: ['friend_request', 'message', 'system'])
                .orderBy('timestamp', descending: true)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            print("Erreur de snapshot: ${snapshot.error}");
            return Center(
                child: Text("Erreur de chargement des notifications",
                    style: TextStyle(color: theme.colorScheme.onSurface)));
          }

          // Debug: Afficher des informations sur les données reçues
          if (snapshot.hasData) {
            print("Nombre de notifications reçues: ${snapshot.data!.docs.length}");
            for (var doc in snapshot.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              print("Notification ID: ${doc.id}, Type: ${data['type']}, Title: ${data['title']}");
            }
          }

          if (FirebaseAuth.instance.currentUser == null) {
            return Center(
                child: Text(
                    "Veuillez vous connecter pour voir les notifications",
                    style: TextStyle(color: theme.colorScheme.onSurface)));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: theme.colorScheme.onSurface.withOpacity(0.4),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aucune notification',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final notification = snapshot.data!.docs[index];
              final notificationData = notification.data() as Map<String, dynamic>;
              final notificationId = notification.id;

              final type = _determineNotificationType(
                notificationData['lieuId']?.toString(),
                notificationData['eventId']?.toString(),
              );
              final style = _getNotificationStyle(type, context);
              final isRead = notificationData['isRead'] == true;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: isDarkMode
                      ? Border.all(color: const Color(0xFF3E3651).withOpacity(0.5), width: 1)
                      : null,
                  boxShadow: isDarkMode
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          )
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            spreadRadius: 1,
                            blurRadius: 5,
                            offset: Offset(0, 3),
                          )
                        ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: style['bgColor'],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      style['icon'],
                      color: style['color'],
                      size: 28,
                    ),
                  ),
                  title: Text(
                    notificationData['title']?.toString() ?? 'Pas de titre',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        notificationData['body']?.toString() ?? 'Pas de contenu',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isRead 
                                ? (isDarkMode ? style['color'].withOpacity(0.15) : style['color'].withOpacity(0.1))
                                : (isDarkMode ? style['color'].withOpacity(0.25) : style['color'].withOpacity(0.2)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isRead ? 'Lu' : 'Nouveau',
                              style: TextStyle(
                                color: style['color'],
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatRelativeTime(notificationData['timestamp'] as Timestamp),
                            style: TextStyle(
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: isRead 
                      ? null
                      : ElevatedButton(
                          onPressed: () async {
                            if (notificationData['lieuId'] != null) {
                              await _approvePlace(notificationData, notificationId, context);
                            } else if (notificationData['eventId'] != null) {
                              await _approveEvent(notificationData, notificationId, context);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Aucun lieu ou événement associé"),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: Colors.white,
                            elevation: isDarkMode ? 2 : 1,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                          ),
                          child: const Text(
                            "Accepter",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                  onTap: () async {
                    await FirebaseFirestore.instance
                        .collection('notifications')
                        .doc(notificationId)
                        .update({'isRead': true});

                    if (notificationData['lieuId'] != null) {
                      Navigator.pushNamed(
                        context,
                        '/details/lieu',
                        arguments: notificationData['lieuId']?.toString(),
                      );
                    } else if (notificationData['eventId'] != null) {
                      Navigator.pushNamed(
                        context,
                        '/details/event',
                        arguments: notificationData['eventId']?.toString(),
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _determineNotificationType(String? lieuId, String? eventId) {
    if (lieuId != null && lieuId.isNotEmpty) return 'lieu';
    if (eventId != null && eventId.isNotEmpty) return 'event';
    return 'default';
  }
}
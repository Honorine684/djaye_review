import 'package:djaye_plus/notification/notification_model.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  _NotificationsPageState createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  Map<String, dynamic> _getNotificationStyle(String type) {
    switch (type) {
      case 'lieu':
        return {
          'icon': Icons.place_outlined,
          'color': Colors.blue[700],
        };
      case 'event':
        return {
          'icon': Icons.event_outlined,
          'color': Colors.purple[700],
        };
      case 'message':
        return {
          'icon': Icons.message_outlined,
          'color': Colors.orange[700],
        };
      default:
        return {
          'icon': Icons.notifications_outlined,
          'color': Colors.grey[700],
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
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          'Notifications',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.more_vert, color: Colors.black87),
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
                .orderBy('timestamp', descending: true)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            print("Erreur de snapshot: ${snapshot.error}");
            return Center(
                child: Text("Erreur de chargement des notifications"));
          }

          if (FirebaseAuth.instance.currentUser == null) {
            return Center(
                child: Text(
                    "Veuillez vous connecter pour voir les notifications"));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                'Aucune notification',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final notification = snapshot.data!.docs[index];
              final notificationData = notification.data() as Map<String, dynamic>;
              final notificationId = notification.id;

              final type = _determineNotificationType(
                notificationData['lieuId']?.toString(),
                notificationData['eventId']?.toString(),
              );
              final style = _getNotificationStyle(type);

              return Container(
                margin: EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.all(12),
                  leading: Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: style['color'].withOpacity(0.1),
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
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 4),
                      Text(
                        notificationData['body']?.toString() ?? 'Pas de contenu',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 8),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: style['color'].withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          notificationData['isRead'] == true ? 'Lu' : 'Nouveau',
                          style: TextStyle(
                            color: style['color'],
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  trailing: notificationData['isRead'] == true
                      ? Text(
                          _formatRelativeTime(notificationData['timestamp'] as Timestamp),
                          style: TextStyle(color: Colors.grey[500], fontSize: 12),
                        )
                      : ElevatedButton(
                          onPressed: () async {
                            if (notificationData['lieuId'] != null) {
                              await _approvePlace(notificationData, notificationId, context);
                            } else if (notificationData['eventId'] != null) {
                              await _approveEvent(notificationData, notificationId, context);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Aucun lieu ou événement associé"),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                          ),
                          child: Text(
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
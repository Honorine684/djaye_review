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

  // Méthode pour formater la date relative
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
            icon: Icon(Icons.delete_outline, color: Colors.black87),
            onPressed: () {
              _markAllAsRead();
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
                    isEqualTo: FirebaseAuth.instance.currentUser!.uid)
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucune notification',
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var notification = snapshot.data!.docs[index];
              var notificationData =
                  notification.data() as Map<String, dynamic>;

              String type = _determineNotificationType(
                notificationData['lieuId'],
                notificationData['eventId'],
              );
              var style = _getNotificationStyle(type);

              return Container(
                margin: EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: notificationData['isRead'] ? Colors.white : Colors.blue[50],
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
                    notificationData['title'],
                    style: TextStyle(
                      fontWeight: notificationData['isRead'] ? FontWeight.normal : FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 4),
                      Text(
                        notificationData['body'],
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        _formatRelativeTime(notificationData['timestamp']),
                        style: TextStyle(
                          color: Colors.grey[500], 
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                  trailing: notificationData['isRead']
                      ? null
                      : Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                          ),
                        ),
                  onTap: () {
                    FirebaseFirestore.instance
                        .collection('notifications')
                        .doc(notification.id)
                        .update({'isRead': true});
                        
                    if (notificationData['lieuId'] != null) {
                      String lieuId = notificationData['lieuId'];
                      Navigator.pushNamed(
                        context,
                        '/details/lieu', 
                        arguments: lieuId,
                      );
                    } else if (notificationData['eventId'] != null) {
                      String eventId = notificationData['eventId'];
                      Navigator.pushNamed(
                        context,
                        '/details/event', 
                        arguments: eventId,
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
    if (lieuId != null) return 'lieu';
    if (eventId != null) return 'event';
    return 'default';
  }
  
  Future<void> _markAllAsRead() async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;
    
    try {
      final unreadNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('receiverId', isEqualTo: currentUserId)
          .where('isRead', isEqualTo: false)
          .get();
      
      final batch = FirebaseFirestore.instance.batch();
      
      for (var doc in unreadNotifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      
      await batch.commit();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Toutes les notifications ont été marquées comme lues'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Erreur lors du marquage des notifications: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la mise à jour des notifications'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
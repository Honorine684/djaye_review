import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:djaye_pro/providers/theme_provider.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  _NotificationsPageState createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  Map<String, dynamic> _getNotificationStyle(String type, BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDarkMode = themeProvider.isDarkMode;
    final colorScheme = Theme.of(context).colorScheme;

    switch (type) {
      case 'lieu':
        return {
          'icon': Icons.place_outlined,
          'color': isDarkMode ? Colors.blue[300] : Colors.blue[700],
        };
      case 'event':
        return {
          'icon': Icons.event_outlined, 
          'color': isDarkMode ? Colors.purple[300] : Colors.purple[700],
        };
      case 'message':
        return {
          'icon': Icons.message_outlined,
          'color': isDarkMode ? Colors.orange[300] : Colors.orange[700],
        };
      default:
        return {
          'icon': Icons.notifications_outlined,
          'color': isDarkMode ? Colors.grey[400] : Colors.grey[700],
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

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: isDarkMode ? colorScheme.background : Colors.grey[100],
      appBar: AppBar(
        title: Text(
          'Notifications',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
        backgroundColor: isDarkMode ? colorScheme.surface : Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(
          color: isDarkMode ? Colors.white : Colors.black87,
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.delete_outline, 
                color: isDarkMode ? Colors.white : Colors.black87),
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
                child: Text("Erreur de chargement des notifications",
                    style: TextStyle(color: colorScheme.onSurface)));
          }

          if (FirebaseAuth.instance.currentUser == null) {
            return Center(
                child: Text(
                    "Veuillez vous connecter pour voir les notifications",
                    style: TextStyle(color: colorScheme.onSurface)));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 80,
                    color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucune notification',
                    style: TextStyle(
                      color: isDarkMode ? Colors.grey[400] : Colors.grey[500],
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
              var style = _getNotificationStyle(type, context);

              return Container(
                margin: EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? notificationData['isRead'] 
                          ? colorScheme.surface 
                          : colorScheme.surface.withOpacity(0.7)
                      : notificationData['isRead'] 
                          ? Colors.white 
                          : Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: isDarkMode 
                          ? Colors.black.withOpacity(0.2)
                          : Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 3,
                      offset: Offset(0, 2),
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
                      fontWeight: notificationData['isRead'] 
                          ? FontWeight.normal 
                          : FontWeight.bold,
                      fontSize: 16,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 4),
                      Text(
                        notificationData['body'],
                        style: TextStyle(
                          color: isDarkMode ? Colors.grey[400] : Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        _formatRelativeTime(notificationData['timestamp']),
                        style: TextStyle(
                          color: isDarkMode ? Colors.grey[500] : Colors.grey[500], 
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
                            color: isDarkMode ? Colors.blue[300] : Colors.blue,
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
          backgroundColor: Theme.of(context).colorScheme.primary,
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
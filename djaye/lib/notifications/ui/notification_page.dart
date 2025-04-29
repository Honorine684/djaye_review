import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:djaye/services/notifications/notification_model.dart';
import 'package:djaye/pages/community/friends/friend_request_screen.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  _NotificationsPageState createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late NotificationService _notificationService;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    _notificationService = await NotificationService.initialize();
    setState(() {
      _isLoading = false;
    });
  }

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
      case 'friend_request':
        return {
          'icon': Icons.person_add_outlined,
          'color': Colors.green[700],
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

  Future<void> _handleFriendRequest(String friendshipId, bool accept) async {
    try {
      final docRef = _firestore.collection('friendships').doc(friendshipId);
      
      if (accept) {
        // Accepter la demande
        await docRef.update({
          'status': 'accepted',
          'acceptedAt': FieldValue.serverTimestamp(),
        });
        
        // Récupérer les données de la demande
        final doc = await docRef.get();
        final data = doc.data();
        if (data != null) {
          final senderId = data['senderId'];
          
          // Récupérer les infos de l'utilisateur courant
          final currentUserId = _auth.currentUser?.uid;
          final userDoc = await _firestore.collection('users').doc(currentUserId).get();
          String userName = 'Utilisateur';
          
          if (userDoc.exists) {
            final userData = userDoc.data()!;
            userName = userData['pseudo'] ?? 
                      '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();
          }
          
          // Envoyer une notification de confirmation
          await _notificationService.sendNotification(
            receiverId: senderId,
            title: 'Demande d\'ami acceptée',
            body: '$userName a accepté votre demande d\'ami',
            type: NotificationType.system,
          );
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Demande d\'ami acceptée'))
        );
      } else {
        // Rejeter la demande
        await docRef.delete();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Demande d\'ami rejetée'))
        );
      }
      
      // Actualiser la liste des notifications
      setState(() {});
      
    } catch (e) {
      print('Erreur lors du traitement de la demande d\'ami: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Une erreur est survenue'))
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
            icon: Icon(Icons.delete_outline, color: Colors.black87),
            onPressed: () {
              _markAllAsRead();
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : StreamBuilder<QuerySnapshot>(
              stream: _auth.currentUser == null
                  ? null
                  : _firestore
                      .collection('notifications')
                      .where('receiverId', isEqualTo: _auth.currentUser!.uid)
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  print("Erreur de snapshot: ${snapshot.error}");
                  return Center(child: Text("Erreur de chargement des notifications"));
                }

                if (_auth.currentUser == null) {
                  return Center(child: Text("Veuillez vous connecter pour voir les notifications"));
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

                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() {});
                  },
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      var notification = snapshot.data!.docs[index];
                      var notificationData = notification.data() as Map<String, dynamic>;
                      
                      // Déterminer le type de notification
                      String type = notificationData['type'] ?? 'system';
                      
                      // Si c'est une demande d'ami, style spécial
                      bool isFriendRequest = type == 'friend_request';
                      
                      var style = _getNotificationStyle(isFriendRequest ? 'friend_request' : _determineNotificationType(
                        notificationData['lieuId'],
                        notificationData['eventId'],
                      ));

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
                        child: Column(
                          children: [
                            ListTile(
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
                                _notificationService.markNotificationAsRead(notification.id);
                                        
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
                            
                            // Boutons d'action pour les demandes d'amitié
                            if (isFriendRequest && notificationData['friendshipId'] != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => _handleFriendRequest(
                                          notificationData['friendshipId'],
                                          false
                                        ),
                                        icon: Icon(Icons.close),
                                        label: Text('Rejeter'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.grey[700],
                                          side: BorderSide(color: Colors.grey[400]!),
                                          padding: EdgeInsets.symmetric(vertical: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => _handleFriendRequest(
                                          notificationData['friendshipId'],
                                          true
                                        ),
                                        icon: Icon(Icons.check),
                                        label: Text('Accepter'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Theme.of(context).colorScheme.primary,
                                          foregroundColor: Colors.white,
                                          padding: EdgeInsets.symmetric(vertical: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => FriendRequestScreen()),
          );
        },
        icon: Icon(Icons.people),
        label: Text('Demandes d\'amis'),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  String _determineNotificationType(String? lieuId, String? eventId) {
    if (lieuId != null) return 'lieu';
    if (eventId != null) return 'event';
    return 'default';
  }
  
  Future<void> _markAllAsRead() async {
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) return;
    
    try {
      final unreadNotifications = await _firestore
          .collection('notifications')
          .where('receiverId', isEqualTo: currentUserId)
          .where('isRead', isEqualTo: false)
          .get();
      
      final batch = _firestore.batch();
      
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
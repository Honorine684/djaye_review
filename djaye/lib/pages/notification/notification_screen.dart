import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/services/friendship/friendship_service.dart';
import 'package:djaye/services/notifications/notification_model.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:intl/intl.dart';
import 'dart:ui';
import 'package:intl/date_symbol_data_local.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  List<NotificationModel> _notifications = [];
  late AnimationController _animationController;
  final FriendshipService _friendshipService = FriendshipService();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    initializeDateFormatting('fr_FR', null).then((_) {
      _loadNotifications();
      _animationController.forward();
    });
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final currentUser = Auth().currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }

      // Récupérer les notifications depuis Firestore
      final snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('receiverId', isEqualTo: currentUser.uid)
          .orderBy('timestamp', descending: true)
          .get();

      List<NotificationModel> loadedNotifications = snapshot.docs
          .map((doc) => NotificationModel.fromMap(doc.id, doc.data()))
          .toList();

      setState(() {
        _notifications = loadedNotifications;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des notifications: $e');
      setState(() {
        _isLoading = false;
      });
      
      // Afficher un message d'erreur à l'utilisateur
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement des notifications')),
      );
    }
  }

  Future<void> _markAsRead(String notificationId) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
      
      setState(() {
        final index = _notifications.indexWhere((notif) => notif.id == notificationId);
        if (index != -1) {
          _notifications[index].isRead = true;
        }
      });
    } catch (e) {
      print('Erreur lors de la mise à jour de la notification: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la mise à jour de la notification')),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final unreadNotifications = _notifications.where((notif) => !notif.isRead).toList();
      
      if (unreadNotifications.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Toutes les notifications sont déjà lues'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
      
      // Mettre à jour les notifications en local
      setState(() {
        for (var notification in _notifications) {
          notification.isRead = true;
        }
      });
      
      // Mettre à jour les notifications sur Firebase
      final batch = FirebaseFirestore.instance.batch();
      for (var notification in unreadNotifications) {
        batch.update(
          FirebaseFirestore.instance.collection('notifications').doc(notification.id),
          {'isRead': true}
        );
      }
      await batch.commit();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Toutes les notifications ont été marquées comme lues'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Erreur lors de la mise à jour des notifications: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la mise à jour des notifications')),
      );
    }
  }

  // Méthode pour gérer les demandes d'amitié
  Future<void> _handleFriendRequest(String? friendshipId, bool accept, NotificationModel notification) async {
    if (friendshipId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Identifiant de demande d\'amitié invalide')),
      );
      return;
    }

    setState(() {
      // Optimistic UI update - marquer la notification comme lue
      final index = _notifications.indexWhere((n) => n.id == notification.id);
      if (index != -1) {
        _notifications[index].isRead = true;
      }
    });
    
    try {
      bool success;
      if (accept) {
        success = await _friendshipService.acceptFriendRequest(friendshipId);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Demande d\'ami acceptée'), backgroundColor: Colors.green),
          );
        }
      } else {
        success = await _friendshipService.rejectFriendRequest(friendshipId);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Demande d\'ami rejetée')),
          );
        }
      }
      
      // Marquer la notification comme lue sur Firebase
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notification.id)
          .update({'isRead': true});
      
      // Recharger les notifications
      _loadNotifications();
    } catch (e) {
      print('Erreur lors du traitement de la demande d\'ami: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Une erreur est survenue'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildGlassmorphicAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _notifications.isEmpty
                ? _buildEmptyState()
                : _buildNotificationsList(),
      ),
    );
  }

  PreferredSizeWidget _buildGlassmorphicAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: AppBar(
            backgroundColor: Colors.white.withOpacity(0.2),
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: DjayeColors.primary),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
            title: const Text(
              'Notifications',
              style: TextStyle(
                color: DjayeColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            flexibleSpace: Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withOpacity(0.2),
                    width: 0.5,
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.done_all, color: DjayeColors.primary),
                onPressed: _markAllAsRead,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Iconsax.notification_bing_outline,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Pas de notifications',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vous n\'avez pas encore reçu de notifications',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsList() {
    Map<String, List<NotificationModel>> groupedNotifications = {};
    
    for (var notification in _notifications) {
      final dateTime = notification.timestamp.toDate();
      final dateKey = _formatDateForGrouping(dateTime);
      
      if (!groupedNotifications.containsKey(dateKey)) {
        groupedNotifications[dateKey] = [];
      }
      
      groupedNotifications[dateKey]!.add(notification);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            DjayeColors.primary.withOpacity(0.05),
            DjayeColors.secondary.withOpacity(0.1),
          ],
        ),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: kToolbarHeight + 36, left: 16, right: 16, bottom: 100),
        itemCount: groupedNotifications.length,
        itemBuilder: (context, index) {
          final dateKey = groupedNotifications.keys.elementAt(index);
          final notificationsForDate = groupedNotifications[dateKey]!;
          
          return FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(
                parent: _animationController,
                curve: Interval(
                  index * 0.1, 
                  index * 0.1 + 0.5,
                  curve: Curves.easeOut,
                ),
              ),
            ),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.2),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: _animationController,
                  curve: Interval(
                    index * 0.1,
                    index * 0.1 + 0.5,
                    curve: Curves.easeOut,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDateHeader(dateKey),
                  ...notificationsForDate.map((notification) {
                    return Column(
                      children: [
                        notification.type == NotificationType.friend_request
                            ? _buildFriendRequestCard(notification)
                            : GestureDetector(
                                onTap: () {
                                  if (!notification.isRead) {
                                    _markAsRead(notification.id);
                                  }
                                  // Action au clic sur la notification
                                  _handleNotificationTap(notification);
                                },
                                child: _buildNotificationCard(notification),
                              ),
                        const SizedBox(height: 12),
                      ],
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleNotificationTap(NotificationModel notification) {
    // Implémenter la navigation selon le type de notification
    switch (notification.type) {
      case NotificationType.event:
        if (notification.eventId != null) {
          // Naviguer vers la page de détail de l'événement
          // Navigator.pushNamed(context, '/event', arguments: notification.eventId);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Navigation vers l\'événement ${notification.eventId}')),
          );
        }
        break;
      case NotificationType.message:
        // Naviguer vers la page de messages
        // Navigator.pushNamed(context, '/messages');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Navigation vers les messages')),
        );
        break;
      case NotificationType.system:
        // Gérer les notifications système (pas de navigation spécifique)
        break;
      case NotificationType.alert:
        // Gérer les alertes
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Notification d\'alerte')),
        );
        break;
      case NotificationType.friend_request:
        // Déjà géré par le widget _buildFriendRequestCard
        break;
       case NotificationType.engagement:
        // Gérer les alertes
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Notification d\'engagement')),
        );
        break;  
    }
  }

  String _formatDateForGrouping(DateTime date) {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return "Aujourd'hui";
    } else if (date.year == yesterday.year && date.month == yesterday.month && date.day == yesterday.day) {
      return "Hier";
    } else {
      return DateFormat('EEEE d MMMM', 'fr_FR').format(date);
    }
  }

  Widget _buildDateHeader(String date) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Text(
              date,
              style: TextStyle(
                color: DjayeColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFriendRequestCard(NotificationModel notification) {
    // Ce widget spécial gère les notifications de demande d'amitié avec des boutons d'action
    final notificationStyle = {
      'icon': Icons.person_add_outlined,
      'color': Colors.green[700],
    };
    
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: notification.isRead 
                ? Colors.white.withOpacity(0.1) 
                : DjayeColors.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                spreadRadius: 1,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: notificationStyle['color'] as Color,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (notificationStyle['color'] as Color).withOpacity(0.3),
                            blurRadius: 8,
                            spreadRadius: 1,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          notificationStyle['icon'] as IconData,
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notification.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              color: notification.isRead 
                                  ? DjayeColors.darkText 
                                  : DjayeColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            notification.body,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 12,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateFormat('HH:mm', 'fr_FR').format(notification.timestamp.toDate()),
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 10,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    if (!notification.isRead)
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: DjayeColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
              
              // Boutons d'action pour les demandes d'amitié
              if (!notification.isRead && notification.friendshipId != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _handleFriendRequest(
                            notification.friendshipId, 
                            false, 
                            notification
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey[700],
                            side: BorderSide(color: Colors.grey[400]!),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Rejeter'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _handleFriendRequest(
                            notification.friendshipId, 
                            true, 
                            notification
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DjayeColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Accepter'),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(NotificationModel notification) {
    final notificationStyle = _getNotificationStyle(notification.type.name);
    
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: notification.isRead 
                ? Colors.white.withOpacity(0.1) 
                : DjayeColors.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                spreadRadius: 1,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: notificationStyle['color'],
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (notificationStyle['color'] as Color).withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      notificationStyle['icon'] as IconData,
                      color: Colors.white,
                      size: 25,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: notification.isRead 
                              ? DjayeColors.darkText 
                              : DjayeColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.body,
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        DateFormat('HH:mm', 'fr_FR').format(notification.timestamp.toDate()),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 10,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                
                if (!notification.isRead)
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: DjayeColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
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
      case 'alert':
        return {
          'icon': Icons.warning_outlined,
          'color': Colors.red[700],
        };
      case 'system':
        return {
          'icon': Icons.info_outlined,
          'color': Colors.green[700],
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
}
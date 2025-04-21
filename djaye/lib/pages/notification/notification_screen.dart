import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:intl/intl.dart';
import 'dart:ui';
import 'package:intl/date_symbol_data_local.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:provider/provider.dart';
// import 'package:djaye_shared_services/djaye_shared_services.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  List<Map<String, dynamic>> _notifications = [];
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _loadNotifications();
    _animationController.forward();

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
    await Future.delayed(const Duration(milliseconds: 800));

    final List<Map<String, dynamic>> mockNotifications = [
      {
        'id': '1',
        'titre': 'Nouveau parcours disponible',
        'body': 'Découvrez notre nouveau parcours "Saveurs de Cotonou" avec les meilleurs restaurants locaux.',
        'type': 'nouveau_parcours',
        'date': DateTime.now().subtract(const Duration(hours: 2)),
        'read': false,
      },
      {
        'id': '2',
        'titre': 'Réduction spéciale',
        'body': 'Profitez d\'une réduction de 20% sur votre prochain parcours en utilisant le code DJAYE20.',
        'type': 'promotion',
        'date': DateTime.now().subtract(const Duration(hours: 6)),
        'read': true,
      },
      {
        'id': '3',
        'titre': 'Votre parcours démarre bientôt',
        'body': 'Votre parcours "Journée détente à Cotonou" commence dans 1 heure. Préparez-vous!',
        'type': 'rappel_parcours',
        'date': DateTime.now().subtract(const Duration(days: 1)),
        'read': false,
      },
      {
        'id': '4',
        'titre': 'Nouvelle fonctionnalité',
        'body': 'Découvrez notre assistant vocal pour créer vos parcours plus facilement. Essayez-le dès maintenant!',
        'type': 'nouvelle_fonctionnalite',
        'date': DateTime.now().subtract(const Duration(days: 1, hours: 12)),
        'read': false,
      },
      {
        'id': '5',
        'titre': 'Mis à jour de votre profil',
        'body': 'Votre profil a été mis à jour avec succès. Vos préférences ont été enregistrées.',
        'type': 'profil',
        'date': DateTime.now().subtract(const Duration(days: 2)),
        'read': true,
      },
      {
        'id': '6',
        'titre': 'Bienvenue sur Djaye',
        'body': 'Bienvenue dans l\'application Djaye! Découvrez votre journée idéale à Cotonou.',
        'type': 'bienvenue',
        'date': DateTime.now().subtract(const Duration(days: 3)),
        'read': true,
      },
    ];

    setState(() {
      _notifications = mockNotifications;
      _isLoading = false;
    });

    /* PARTIE À DÉCOMMENTER POUR LA CONNEXION FIREBASE
    try {
      final authService = Provider.of<Auth>(context, listen: false);
      final userId = authService.getCurrentUser()?.uid;
      
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('idUser', isEqualTo: userId)
          .orderBy('date', descending: true)
          .get();

      final List<Map<String, dynamic>> loadedNotifications = snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'titre': data['titre'] ?? '',
          'body': data['body'] ?? '',
          'type': data['type'] ?? 'default',
          'date': (data['date'] as Timestamp).toDate(),
          'read': data['read'] ?? false,
        };
      }).toList();

      setState(() {
        _notifications = loadedNotifications;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des notifications: $e');
      setState(() {
        _isLoading = false;
      });
    }
    */
  }

  Future<void> _markAsRead(String notificationId) async {
    setState(() {
      final index = _notifications.indexWhere((notif) => notif['id'] == notificationId);
      if (index != -1) {
        _notifications[index]['read'] = true;
      }
    });

    /*
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'read': true});
      
      setState(() {
        final index = _notifications.indexWhere((notif) => notif['id'] == notificationId);
        if (index != -1) {
          _notifications[index]['read'] = true;
        }
      });
    } catch (e) {
      print('Erreur lors de la mise à jour de la notification: $e');
    }
    */
  }

  Future<void> _markAllAsRead() async {
    setState(() {
      for (var notification in _notifications) {
        notification['read'] = true;
      }
    });

    /*
    try {
      final unreadIds = _notifications
          .where((notif) => notif['read'] == false)
          .map((notif) => notif['id'])
          .toList();
      
      for (String id in unreadIds) {
        await FirebaseFirestore.instance
            .collection('notifications')
            .doc(id)
            .update({'read': true});
      }
    } catch (e) {
      print('Erreur lors de la mise à jour des notifications: $e');
    }
    */

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Toutes les notifications ont été marquées comme lues'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildGlassmorphicAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? _buildEmptyState()
              : _buildNotificationsList(),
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
    Map<String, List<Map<String, dynamic>>> groupedNotifications = {};
    
    for (var notification in _notifications) {
      final date = notification['date'] as DateTime;
      final dateKey = _formatDateForGrouping(date);
      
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
                        GestureDetector(
                          onTap: () {
                            if (notification['read'] == false) {
                              _markAsRead(notification['id']);
                            }
                            // Action au clic sur la notification
                            // TODO: Implémenter la navigation vers le contenu lié à la notification
                          },
                          child: _buildNotificationCard(notification),
                        ),
                        const SizedBox(height: 12),
                      ],
                    );
                  }).toList(),
                ],
              ),
            ),
          );
        },
      ),
    );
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

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    final visualInfo = _getVisualInfo(notification['type']);
    
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: notification['read'] 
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
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: visualInfo['colors'],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: visualInfo['colors'][0].withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      visualInfo['icon'],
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
                        notification['titre'],
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: notification['read'] 
                              ? DjayeColors.darkText 
                              : DjayeColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification['body'],
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        DateFormat('HH:mm', 'fr_FR').format(notification['date']),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 10,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                
                if (!notification['read'])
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

  Map<String, dynamic> _getVisualInfo(String type) {
    switch (type) {
      case 'nouveau_parcours':
        return {
          'icon': Iconsax.map_bold,
          'colors': [DjayeColors.primary, DjayeColors.secondary],
        };
      case 'promotion':
        return {
          'icon': Icons.local_offer,
          'colors': [Colors.orange, Colors.amber],
        };
      case 'rappel_parcours':
        return {
          'icon': Icons.alarm,
          'colors': [Colors.pink[300]!, Colors.pink[100]!],
        };
      case 'paiement':
        return {
          'icon': Icons.payment_outlined,
          'colors': [Colors.green, Colors.green[200]!],
        };
      case 'nouvelle_fonctionnalite':
        return {
          'icon': Iconsax.add_circle_bold,
          'colors': [Colors.blue, Colors.blue[200]!],
        };
      case 'profil':
        return {
          'icon': Icons.person_outline,
          'colors': [Colors.purple, Colors.purple[200]!],
        };
      case 'bienvenue':
        return {
          'icon': Icons.emoji_emotions_outlined,
          'colors': [Colors.teal, Colors.teal[200]!],
        };
      default:
        return {
          'icon': Iconsax.notification_bing_bold,
          'colors': [DjayeColors.primary, DjayeColors.secondary],
        };
    }
  }
}
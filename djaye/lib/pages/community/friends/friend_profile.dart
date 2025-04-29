import 'package:djaye/services/friendship/friendship_service.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/pages/chat/chat_page.dart';
import 'package:djaye/utils/mood_emojis.dart';
import 'dart:ui';

class FriendProfileScreen extends StatefulWidget {
  final String userId;

  const FriendProfileScreen({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  _FriendProfileScreenState createState() => _FriendProfileScreenState();
}

class _FriendProfileScreenState extends State<FriendProfileScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FriendshipService _friendshipService = FriendshipService();
  
  bool _isLoading = true;
  Map<String, dynamic> _userData = {};
  String _friendshipStatus = 'none';
  
  @override
  void initState() {
    super.initState();
    _loadUserData();
  }
  
  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final userDoc = await _firestore.collection('users').doc(widget.userId).get();
      
      if (!userDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Utilisateur introuvable'))
        );
        Navigator.pop(context);
        return;
      }
      
      final userData = userDoc.data()!;
      
      final statusDoc = await _firestore.collection('users_status').doc(widget.userId).get();
      final bool isOnline = statusDoc.exists ? 
          (statusDoc.data() as Map<String, dynamic>)['isOnline'] ?? false : false;
      
      // Récupération du statut d'amitié
      final friendshipStatus = await _friendshipService.getFriendshipStatus(widget.userId);
      
      setState(() {
        _userData = {
          ...userData,
          'id': widget.userId,
          'isOnline': isOnline,
        };
        _friendshipStatus = friendshipStatus;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des données utilisateur: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Une erreur est survenue'))
      );
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  Future<void> _sendFriendRequest() async {
    setState(() {
      _friendshipStatus = 'sending';
    });
    
    final String? friendshipId = await _friendshipService.sendFriendRequest(widget.userId);
    
    setState(() {
      if (friendshipId != null) {
        _friendshipStatus = 'sent';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Demande d\'ami envoyée'),
            backgroundColor: Colors.green,
          )
        );
      } else {
        _friendshipStatus = 'none';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Échec de l\'envoi de la demande'),
            backgroundColor: Colors.red,
          )
        );
      }
    });
  }
  
  Future<void> _cancelFriendRequest() async {
    try {
      // Trouver la demande d'ami en attente
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('senderId', isEqualTo: _auth.currentUser!.uid)
          .where('recipientId', isEqualTo: widget.userId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();
          
      if (querySnapshot.docs.isNotEmpty) {
        // Suppression de la demande
        await querySnapshot.docs.first.reference.delete();
        
        setState(() {
          _friendshipStatus = 'none';
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Demande d\'ami annulée'))
        );
      }
    } catch (e) {
      print('Erreur lors de l\'annulation de la demande d\'ami: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Une erreur est survenue'))
      );
    }
  }
  
  Future<void> _unfriend() async {
    try {
      // Trouver le document d'amitié
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('users', arrayContains: _auth.currentUser!.uid)
          .get();
          
      for (var doc in querySnapshot.docs) {
        final List<String> users = List<String>.from(doc.data()['users']);
        if (users.contains(widget.userId)) {
          // Suppression de l'amitié
          await doc.reference.delete();
          
          setState(() {
            _friendshipStatus = 'none';
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ami retiré de vos contacts'))
          );
          
          break;
        }
      }
    } catch (e) {
      print('Erreur lors de la suppression de l\'ami: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Une erreur est survenue'))
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading 
          ? Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                _buildSliverAppBar(),
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildActionButtons(),
                      _buildUserInfo(),
                      _buildStatistics(),
                      _buildRecentActivities(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
  
  Widget _buildSliverAppBar() {
    final String name = _userData['pseudo'] ?? 
                        '${_userData['prenom'] ?? ''} ${_userData['nom'] ?? ''}'.trim();
    final String photoUrl = _userData['photo'] ?? '';
    final String mood = _userData['mood'] ?? '';
    final bool isOnline = _userData['isOnline'] ?? false;
    
    final Color moodColor = Color(MoodUtils.getMoodColor(mood));
    final String moodEmoji = MoodUtils.getMoodEmoji(mood);
    
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      stretch: true,
      backgroundColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Image d'arrière-plan
            photoUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: photoUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: moodColor.withOpacity(0.3),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: moodColor.withOpacity(0.3),
                      child: Icon(
                        Icons.person,
                        size: 100,
                        color: Colors.white.withOpacity(0.5),
                      ),
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          moodColor.withOpacity(0.7),
                          moodColor.withOpacity(0.3),
                        ],
                      ),
                    ),
                    child: Icon(
                      Icons.person,
                      size: 100,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
            
            // Overlay gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.1),
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
            ),
            
            // Informations de l'utilisateur
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                children: [
                  if (isOnline)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      margin: EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'En ligne',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  
                  Text(
                    name,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(height: 8),
                  
                  if (mood.isNotEmpty)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      margin: EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: moodColor.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            moodEmoji,
                            style: TextStyle(
                              fontSize: 18,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            mood,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.more_vert),
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => _buildMoreOptionsSheet(),
            );
          },
        ),
      ],
    );
  }
  
  Widget _buildActionButtons() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (_friendshipStatus == 'friends') ...[
            _buildActionButton(
              icon: Icons.message,
              label: 'Message',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(
                      receiverUserId: widget.userId,
                      receiverUserName: _userData['pseudo'] ?? 
                                       '${_userData['prenom'] ?? ''} ${_userData['nom'] ?? ''}'.trim(),
                      receiverPhotoUrl: _userData['photo'] ?? '',
                      isOnline: _userData['isOnline'] ?? false,
                    ),
                  ),
                );
              },
            ),
            _buildActionButton(
              icon: Icons.person_remove,
              label: 'Retirer',
              onTap: _unfriend,
              isDestructive: true,
            ),
          ] else if (_friendshipStatus == 'sent') ...[
            _buildActionButton(
              icon: Icons.hourglass_empty,
              label: 'En attente',
              onTap: null,
              color: Colors.orange,
            ),
            _buildActionButton(
              icon: Icons.cancel,
              label: 'Annuler',
              onTap: _cancelFriendRequest,
              isDestructive: true,
            ),
          ] else if (_friendshipStatus == 'received') ...[
            _buildActionButton(
              icon: Icons.check,
              label: 'Accepter',
              onTap: () {
              },
              color: Colors.green,
            ),
            _buildActionButton(
              icon: Icons.close,
              label: 'Rejeter',
              onTap: () {
              },
              isDestructive: true,
            ),
          ] else if (_friendshipStatus == 'sending') ...[
            _buildActionButton(
              icon: Icons.hourglass_empty,
              label: 'Envoi...',
              onTap: null,
              color: Colors.grey,
            ),
          ] else ...[
            _buildActionButton(
              icon: Icons.person_add,
              label: 'Ajouter',
              onTap: _sendFriendRequest,
            ),
          ],
          
          _buildActionButton(
            icon: Icons.share,
            label: 'Partager',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Fonctionnalité de partage à venir'))
              );
            },
          ),
        ],
      ),
    );
  }
  
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    Color? color,
    bool isDestructive = false,
  }) {
    final theme = Theme.of(context);
    final buttonColor = isDestructive 
        ? Colors.red 
        : (color ?? theme.colorScheme.primary);
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1.0,
        child: Container(
          width: 80,
          child: Column(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: buttonColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: buttonColor.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  icon,
                  color: buttonColor,
                  size: 24,
                ),
              ),
              SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize:
                   14,
                  color: buttonColor,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildUserInfo() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GlassmorphicContainer(
        borderRadius: 16,
        blur: 10,
        opacity: 0.1,
        color: Colors.white,
        borderColor: Colors.white.withOpacity(0.2),
        borderWidth: 1.5,
        boxShadow: BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 10,
          spreadRadius: 1,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Informations',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16),
              
              if (_userData['location'] != null && _userData['location'].isNotEmpty)
                _buildInfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Lieu',
                  value: _userData['location'],
                ),
                
              if (_userData['phone'] != null && _userData['phone'].isNotEmpty)
                _buildInfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Téléphone',
                  value: _userData['phone'],
                ),
                
              if (_userData['email'] != null && _userData['email'].isNotEmpty)
                _buildInfoRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: _userData['email'],
                ),
                
              if (_userData['bio'] != null && _userData['bio'].isNotEmpty)
                _buildInfoRow(
                  icon: Icons.info_outline,
                  label: 'Bio',
                  value: _userData['bio'],
                ),
                
              if (_userData['timestamp'] != null)
                _buildInfoRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Membre depuis',
                  value: _formatDate(_userData['timestamp']),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  String _formatDate(Timestamp timestamp) {
    final date = timestamp.toDate();
    final month = _getMonthName(date.month);
    return '${date.day} $month ${date.year}';
  }
  
  String _getMonthName(int month) {
    final months = [
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
      'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
    ];
    return months[month - 1];
  }
  
  Widget _buildStatistics() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              icon: Icons.place_outlined,
              value: '12',
              label: 'Lieux visités',
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              icon: Icons.event_outlined,
              value: '5',
              label: 'Événements',
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              icon: Icons.people_outline,
              value: '8',
              label: 'Amis',
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return GlassmorphicContainer(
      borderRadius: 16,
      blur: 10,
      opacity: 0.1,
      color: Colors.white,
      borderColor: Colors.white.withOpacity(0.2),
      borderWidth: 1.5,
      boxShadow: BoxShadow(
        color: Colors.black.withOpacity(0.05),
        blurRadius: 10,
        spreadRadius: 0,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
            SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRecentActivities() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Activités récentes',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 12),
          
          // Activité simulée
          _buildActivityItem(
            icon: Icons.place,
            color: Colors.blue,
            title: 'A visité Plage Obama',
            time: 'Il y a 2 jours',
          ),
          
          _buildActivityItem(
            icon: Icons.event,
            color: Colors.purple,
            title: 'A participé à Festival des Arts',
            time: 'La semaine dernière',
          ),
          
          _buildActivityItem(
            icon: Icons.restaurant,
            color: Colors.orange,
            title: 'A apprécié Restaurant Le Privilège',
            time: 'Il y a 2 semaines',
          ),
          
          // Bouton pour voir plus
          Center(
            child: OutlinedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Fonctionnalité à venir'))
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
                side: BorderSide(color: Theme.of(context).colorScheme.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text('Voir toutes les activités'),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildActivityItem({
    required IconData icon,
    required Color color,
    required String title,
    required String time,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  time,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMoreOptionsSheet() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 5,
            margin: EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          
          _buildOptionItem(
            icon: Icons.report_outlined,
            title: 'Signaler cet utilisateur',
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Fonctionnalité de signalement à venir'))
              );
            },
            isDestructive: true,
          ),
          
          _buildOptionItem(
            icon: Icons.block_outlined,
            title: 'Bloquer cet utilisateur',
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Fonctionnalité de blocage à venir'))
              );
            },
            isDestructive: true,
          ),
          
          SizedBox(height: 16),
          
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              minimumSize: Size(double.infinity, 56),
            ),
            child: Text('Annuler'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildOptionItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final textColor = isDestructive ? Colors.red : Colors.black87;
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Icon(
              icon,
              color: textColor,
              size: 24,
            ),
            SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                color: textColor,
                fontWeight: isDestructive ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
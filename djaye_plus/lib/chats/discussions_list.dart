import 'package:djaye_plus/chats/discussions.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PartnerAdminChatScreen extends StatefulWidget {
  const PartnerAdminChatScreen({super.key});

  @override
  State<PartnerAdminChatScreen> createState() => _PartnerAdminChatScreenState();
}

class _PartnerAdminChatScreenState extends State<PartnerAdminChatScreen> {
  late TextEditingController _searchController;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _eligibleUsers = [];
  List<Map<String, dynamic>> _chats = [];
  bool _isLoading = true;
  String? _currentUserRole;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _checkUserEligibility();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkUserEligibility() async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return;

      final userDoc = await _firestore.collection('users').doc(currentUserId).get();
      if (!userDoc.exists) return;

      final userData = userDoc.data()!;
      final userRole = userData['role'] as String?;

      if (userRole != 'partenaire' && userRole != 'admin') {
        // L'utilisateur n'a pas les droits d'accès
        _showAccessDeniedDialog();
        return;
      }

      setState(() {
        _currentUserRole = userRole;
      });

      await _loadEligibleUsers();
      await _loadRecentChats();
    } catch (e) {
      print('Erreur lors de la vérification des droits: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showAccessDeniedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Accès refusé'),
        content: Text('Seuls les partenaires et administrateurs peuvent accéder à cette section.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop(); // Retour à l'écran précédent
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _loadEligibleUsers() async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return;

      final usersSnapshot = await _firestore
          .collection('users')
          .where('role', whereIn: ['partenaire', 'admin'])
          .get();

      List<Map<String, dynamic>> eligibleUsers = [];

      for (var doc in usersSnapshot.docs) {
        final userData = doc.data();
        final userId = doc.id;

        // Exclure l'utilisateur actuel
        if (userId == currentUserId) continue;

        final String name = userData['pseudo'] ??
            '${userData['prenom']} ${userData['nom']}';
        final String photoUrl = userData['photo'] ?? '';
        final String role = userData['role'] ?? '';

        // Récupérer le statut en ligne
        DocumentSnapshot? statusDoc;
        try {
          statusDoc = await _firestore.collection('users_status').doc(userId).get();
        } catch (e) {
          print('Erreur lors de la récupération du statut: $e');
        }

        final bool isActive = statusDoc != null && statusDoc.exists
            ? (statusDoc.data() as Map<String, dynamic>)['isOnline'] ?? false
            : false;

        eligibleUsers.add({
          'id': userId,
          'name': name,
          'avatar': photoUrl,
          'isActive': isActive,
          'role': role,
        });
      }

      setState(() {
        _eligibleUsers = eligibleUsers;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des utilisateurs éligibles: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadRecentChats() async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return;

      final chatRoomsSnapshot = await _firestore
          .collection('chat_rooms')
          .where('participants', arrayContains: currentUserId)
          .orderBy('lastActivity', descending: true)
          .limit(20)
          .get();

      List<Map<String, dynamic>> chats = [];

      for (var doc in chatRoomsSnapshot.docs) {
        final data = doc.data();

        if (data['lastMessage'] == null) continue;

        final List<String> participants =
            List<String>.from(data['participants'] ?? []);

        final bool isGroup = data['isGroup'] ?? false;
        if (isGroup) continue;

        final otherUserId = participants.firstWhere((id) => id != currentUserId,
            orElse: () => '');
        if (otherUserId.isEmpty) continue;

        final userDoc = await _firestore.collection('users').doc(otherUserId).get();
        if (!userDoc.exists) continue;

        final userData = userDoc.data()!;
        final userRole = userData['role'] as String?;
        
        if (userRole != 'partenaire' && userRole != 'admin') continue;

        final lastMessageData = data['lastMessage'] as Map<String, dynamic>;
        final lastMessageTimestamp = lastMessageData['timestamp'] as Timestamp?;
        final lastMessageText = lastMessageData['text'] as String? ?? '';
        final lastMessageSenderId = lastMessageData['senderId'] as String? ?? '';

        String timeFormatted = '';
        if (lastMessageTimestamp != null) {
          final now = DateTime.now();
          final messageTime = lastMessageTimestamp.toDate();
          final difference = now.difference(messageTime);

          if (difference.inMinutes < 1) {
            timeFormatted = 'À l\'instant';
          } else if (difference.inMinutes < 60) {
            timeFormatted = '${difference.inMinutes} mins';
          } else if (difference.inHours < 24) {
            timeFormatted = '${difference.inHours} hrs';
          } else if (difference.inDays < 7) {
            timeFormatted = '${difference.inDays} jours';
          } else {
            timeFormatted = 'Il y a une semaine';
          }
        }

        bool hasUnread = false;
        final readBy = List<String>.from(lastMessageData['readBy'] ?? []);
        if (lastMessageSenderId != currentUserId &&
            !readBy.contains(currentUserId)) {
          hasUnread = true;
        }

        chats.add({
          'id': doc.id,
          'name': userData['pseudo'] ?? '${userData['prenom']} ${userData['nom']}',
          'avatar': userData['photo'] ?? '',
          'lastMessage': lastMessageText,
          'time': timeFormatted,
          'hasUnread': hasUnread,
          'userId': otherUserId,
          'role': userRole,
        });
      }

      setState(() {
        _chats = chats;
      });
    } catch (e) {
      print('Erreur lors du chargement des chats: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_currentUserRole == null) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        body: Center(
          child: CircularProgressIndicator(color: colorScheme.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(colorScheme),
            _buildEligibleUsersSection(colorScheme),
            _buildSearchBar(colorScheme),
            _buildChatHeader(colorScheme),
            Expanded(child: _buildChatList(colorScheme)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colorScheme.primary.withOpacity(0.08),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chat Professionnel',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                'Partenaires & Administrateurs',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.primary.withOpacity(0.7),
                ),
              ),
            ],
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _currentUserRole?.toUpperCase() ?? '',
              style: TextStyle(
                color: colorScheme.primary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEligibleUsersSection(ColorScheme colorScheme) {
    if (_isLoading) {
      return Container(
        height: 120,
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: CircularProgressIndicator(color: colorScheme.primary),
        ),
      );
    }

    if (_eligibleUsers.isEmpty) {
      return Container(
        height: 120,
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.people_outline, size: 28, color: Colors.grey[400]),
              SizedBox(height: 6),
              Text(
                'Aucun partenaire/admin connecté',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      height: 120,
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 8),
            child: Text(
              'Utilisateurs disponibles',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colorScheme.primary,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 8),
              itemCount: _eligibleUsers.length,
              itemBuilder: (context, index) {
                final user = _eligibleUsers[index];
                return _buildUserCard(user, colorScheme);
              },
            ),
          ),
        ],
      ),
    );
  }

Widget _buildUserCard(Map<String, dynamic> user, ColorScheme colorScheme) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              receiverUserId: user['id'],
              receiverUserName: user['name'],
              receiverPhotoUrl: user['avatar'],
              isOnline: user['isActive'],
            ),
          ),
        ).then((_) => _loadRecentChats());
      },
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: 75,
            maxWidth: 75,
            maxHeight: 85, // Ajout d'une hauteur maximale
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar avec indicateurs
              SizedBox(
                height: 50,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: user['role'] == 'admin'
                              ? Colors.red.withOpacity(0.3)
                              : colorScheme.primary.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(25),
                        child: user['avatar'].isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: user['avatar'],
                                fit: BoxFit.cover,
                                placeholder: (_, __) => 
                                    Container(color: Colors.grey[200]),
                                errorWidget: (_, __, ___) => 
                                    Icon(Icons.person, size: 20),
                              )
                            : Icon(Icons.person, size: 20),
                      ),
                    ),
                    // Indicateur en ligne
                    if (user['isActive'])
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      ),
                    // Indicateur de rôle
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(1.5),
                        decoration: BoxDecoration(
                          color: user['role'] == 'admin' ? Colors.red : Colors.blue,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          user['role'] == 'admin' 
                              ? Icons.admin_panel_settings 
                              : Icons.business,
                          color: Colors.white,
                          size: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Section texte avec gestion flexible de l'espace
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2), // Réduction de l'espacement
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Nom d'utilisateur
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 70,
                          maxHeight: 16, // Limitation de la hauteur
                        ),
                        child: Text(
                          user['name'],
                          style: const TextStyle(
                            fontSize: 10, // Réduction de la taille
                            fontWeight: FontWeight.w500,
                            height: 1.1, // Réduction de l'interligne
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      
                      // Rôle avec espacement réduit
                      const SizedBox(height: 1),
                      
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: 12, // Limitation de la hauteur
                        ),
                        child: Text(
                          user['role'].toUpperCase(),
                          style: TextStyle(
                            fontSize: 8, // Réduction de la taille
                            color: user['role'] == 'admin' ? Colors.red : Colors.blue,
                            fontWeight: FontWeight.bold,
                            height: 1.0, // Réduction de l'interligne
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildSearchBar(ColorScheme colorScheme) {
    return Container(
      margin: EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          // Implémentation de la recherche locale
          setState(() {
            if (value.isEmpty) {
              // Recharger tous les utilisateurs
              _loadEligibleUsers();
            } else {
              // Filtrer les utilisateurs localement
              _eligibleUsers = _eligibleUsers.where((user) {
                return user['name'].toLowerCase().contains(value.toLowerCase()) ||
                       user['role'].toLowerCase().contains(value.toLowerCase());
              }).toList();
            }
          });
        },
        decoration: InputDecoration(
          hintText: 'Rechercher un partenaire ou admin...',
          hintStyle: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Icon(Icons.search, color: colorScheme.primary),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
      ),
    );
  }

  Widget _buildChatHeader(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              SizedBox(width: 10),
              Text(
                'Conversations',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: () {
              _loadRecentChats();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Conversations rafraîchies')),
              );
            },
            icon: Icon(Icons.refresh, color: colorScheme.primary),
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
    );
  }

  Widget _buildChatList(ColorScheme colorScheme) {
    if (_chats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              'Aucune conversation',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            SizedBox(height: 8),
            Text(
              'Commencez à discuter avec vos collègues',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await _loadRecentChats();
      },
      color: colorScheme.primary,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 16),
        itemCount: _chats.length,
        itemBuilder: (context, index) {
          final chat = _chats[index];
          return _buildChatItem(chat, colorScheme);
        },
      ),
    );
  }

  Widget _buildChatItem(Map<String, dynamic> chat, ColorScheme colorScheme) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatScreen(
                  receiverUserId: chat['userId'],
                  receiverUserName: chat['name'],
                  receiverPhotoUrl: chat['avatar'],
                  isOnline: false,
                ),
              ),
            ).then((_) {
              _loadRecentChats();
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: chat['role'] == 'admin' 
                              ? Colors.red.withOpacity(0.3)
                              : colorScheme.primary.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: chat['avatar'].isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: chat['avatar'],
                                fit: BoxFit.cover,
                                placeholder: (context, url) =>
                                    Container(color: Colors.grey[200]),
                                errorWidget: (context, url, error) =>
                                    Icon(Icons.error),
                              )
                            : Icon(Icons.person, color: Colors.grey[400], size: 30),
                      ),
                    ),
                    if (chat['hasUnread'])
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: colorScheme.secondary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    // Badge de rôle
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: chat['role'] == 'admin' ? Colors.red : Colors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                        child: Icon(
                          chat['role'] == 'admin' ? Icons.admin_panel_settings : Icons.business,
                          color: Colors.white,
                          size: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            chat['name'],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                          SizedBox(width: 8),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: chat['role'] == 'admin' 
                                  ? Colors.red.withOpacity(0.1)
                                  : Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              chat['role'].toUpperCase(),
                              style: TextStyle(
                                color: chat['role'] == 'admin' ? Colors.red : Colors.blue,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6),
                      Text(
                        chat['lastMessage'],
                        style: TextStyle(
                          color: chat['hasUnread'] ? Colors.black87 : Colors.grey[600],
                          fontSize: 14,
                          fontWeight: chat['hasUnread'] ? FontWeight.w500 : FontWeight.normal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        chat['time'],
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
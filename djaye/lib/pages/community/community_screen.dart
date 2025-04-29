import 'package:djaye/pages/chat/chat_page.dart';
import 'package:djaye/pages/community/active_user_tooltip.dart';
import 'package:djaye/pages/community/user_search_screen.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/utils/mood_emojis.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({Key? key}) : super(key: key);

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late TextEditingController _searchController;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _friends = [];
  List<Map<String, dynamic>> _chats = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _loadFriends();
    _loadRecentChats();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return;

      
      final friendshipsSnapshot = await _firestore
          .collection('friendships')
          .where('users', arrayContains: currentUserId)
          .where('status', isEqualTo: 'accepted')
          .get();

      List<Map<String, dynamic>> friends = [];

      for (var doc in friendshipsSnapshot.docs) {
        final data = doc.data();
        final List<String> users = List<String>.from(data['users']);

        
        final friendId = users.firstWhere((id) => id != currentUserId);

        
        final friendDoc =
            await _firestore.collection('users').doc(friendId).get();
        if (!friendDoc.exists) continue;

        final friendData = friendDoc.data()!;
        final String name = friendData['pseudo'] ??
            '${friendData['prenom']} ${friendData['nom']}';
        final String photoUrl = friendData['photo'] ?? '';

        
        
        DocumentSnapshot? statusDoc;
        try {
          statusDoc =
              await _firestore.collection('users_status').doc(friendId).get();
        } catch (e) {
          print('Erreur lors de la récupération du statut: $e');
        }

        final bool isActive = statusDoc != null && statusDoc.exists
            ? (statusDoc.data() as Map<String, dynamic>)['isOnline'] ?? false
            : false;
        final String mood = friendData['mood'] ?? '';

        friends.add({
          'id': friendId,
          'name': name,
          'avatar': photoUrl,
          'isActive': isActive,
          'mood': mood,
          'currentPath': friendData['currentActivity'] ?? '',
          'age': friendData['age'] ?? 20,
        });
      }

      setState(() {
        _friends = friends;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des amis: $e');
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
          .limit(10)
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

        
        final userDoc =
            await _firestore.collection('users').doc(otherUserId).get();
        if (!userDoc.exists) continue;

        final userData = userDoc.data()!;

        
        final lastMessageData = data['lastMessage'] as Map<String, dynamic>;
        final lastMessageTimestamp = lastMessageData['timestamp'] as Timestamp?;
        final lastMessageText = lastMessageData['text'] as String? ?? '';
        final lastMessageSenderId =
            lastMessageData['senderId'] as String? ?? '';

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
          'name':
              userData['pseudo'] ?? '${userData['prenom']} ${userData['nom']}',
          'age': userData['age'] ?? 20,
          'avatar': userData['photo'] ?? '',
          'lastMessage': lastMessageText,
          'time': timeFormatted,
          'hasUnread': hasUnread,
          'userId': otherUserId,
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

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(colorScheme),
            _buildFollowedUsersSection(colorScheme),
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
          Text(
            'COMMUNAUTÉ',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
              letterSpacing: 1.2,
            ),
          ),
          Row(
            children: [
              // Bouton de recherche utilisateur
              IconButton(
                icon: Icon(
                  Icons.person_add_alt_rounded,
                  color: colorScheme.primary,
                  size: 26,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => UserSearchScreen()),
                  ).then((_) {
                    _loadFriends();
                  });
                },
              ),
              IconButton(
                icon: Icon(
                  Icons.notifications_none_rounded,
                  color: colorScheme.primary,
                  size: 26,
                ),
                onPressed: () {
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFollowedUsersSection(ColorScheme colorScheme) {
    if (_isLoading) {
      return Container(
        height: 138,
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: CircularProgressIndicator(
            color: colorScheme.primary,
          ),
        ),
      );
    }

    if (_friends.isEmpty) {
      return Container(
        height: 138,
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.people_outline,
                size: 32,
                color: Colors.grey[400],
              ),
              SizedBox(height: 8),
              Text(
                'Aucun ami pour le moment',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 4),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => UserSearchScreen()),
                  ).then((_) {
                    _loadFriends();
                  });
                },
                child: Text('Rechercher des amis'),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      height: 138,
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Text(
              'Amis',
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
              padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
              itemCount: _friends.length,
              itemBuilder: (context, index) {
                final user = _friends[index];

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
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
                      ).then((_) {
                        _loadRecentChats();
                      });
                    },
                    child: ActiveUserWidget(
                      user: user,
                      animationController: _animationController,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme colorScheme) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => UserSearchScreen()),
        ).then((_) {
          _loadFriends();
        });
      },
      child: Container(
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
          enabled: false,
          decoration: InputDecoration(
            hintText: 'Rechercher un ami...',
            hintStyle: TextStyle(
              color: Colors.grey[400],
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Icon(
              Icons.search,
              color: colorScheme.primary,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          ),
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
                'Messages',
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
                SnackBar(content: Text('Messages rafraîchis')),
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
            Icon(
              Icons.chat_bubble_outline,
              size: 48,
              color: Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Aucune conversation',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Commencez à discuter avec vos amis',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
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
                        isOnline: false, //@todo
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
                      // Avatar
                      Stack(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                  spreadRadius: 0,
                                ),
                              ],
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
                                  : Icon(Icons.person,
                                      color: Colors.grey[400], size: 30),
                            ),
                          ),

                          // Indicateur de non-lu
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
                                  border:
                                      Border.all(color: Colors.white, width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: colorScheme.secondary
                                          .withOpacity(0.3),
                                      blurRadius: 4,
                                      spreadRadius: 0,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(width: 14),

                      // Information sur le chat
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
                                SizedBox(width: 4),
                                if (chat['age'] != null)
                                  Text(
                                    '${chat['age']}',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                              ],
                            ),
                            SizedBox(height: 6),
                            Text(
                              chat['lastMessage'],
                              style: TextStyle(
                                color: chat['hasUnread']
                                    ? Colors.black87
                                    : Colors.grey[600],
                                fontSize: 14,
                                fontWeight: chat['hasUnread']
                                    ? FontWeight.w500
                                    : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      // Timestamp
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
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
        },
      ),
    );
  }
}

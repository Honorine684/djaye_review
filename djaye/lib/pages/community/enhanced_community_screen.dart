import 'package:djaye/pages/community/friends/active_friends_list.dart';
import 'package:djaye/pages/community/friends/friend_request_screen.dart';
import 'package:djaye/services/friendship/friendship_service.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/pages/community/user_search_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:djaye/pages/chat/chat_page.dart';

class EnhancedCommunityScreen extends StatefulWidget {
  const EnhancedCommunityScreen({Key? key}) : super(key: key);

  @override
  _EnhancedCommunityScreenState createState() => _EnhancedCommunityScreenState();
}

class _EnhancedCommunityScreenState extends State<EnhancedCommunityScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FriendshipService _friendshipService = FriendshipService();
  
  List<Map<String, dynamic>> _pendingRequests = [];
  List<Map<String, dynamic>> _recentChats = [];
  bool _isLoadingRequests = true;
  bool _isLoadingChats = true;
  
  @override
  void initState() {
    super.initState();
    _loadPendingRequests();
    _loadRecentChats();
  }
  
  Future<void> _loadPendingRequests() async {
    setState(() {
      _isLoadingRequests = true;
    });
    
    try {
      _pendingRequests = await _friendshipService.getReceivedFriendRequests();
      
      setState(() {
        _isLoadingRequests = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des demandes d\'amitié: $e');
      setState(() {
        _isLoadingRequests = false;
      });
    }
  }
  
  Future<void> _loadRecentChats() async {
    setState(() {
      _isLoadingChats = true;
    });
    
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
        
        final List<String> participants = List<String>.from(data['participants'] ?? []);
        
        
        final bool isGroup = data['isGroup'] ?? false;
        if (isGroup) continue;
        
        
        final otherUserId = participants.firstWhere(
          (id) => id != currentUserId, 
          orElse: () => ''
        );
        if (otherUserId.isEmpty) continue;
        
        
        final userDoc = await _firestore.collection('users').doc(otherUserId).get();
        if (!userDoc.exists) continue;
        
        final userData = userDoc.data()!;
        
        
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
            timeFormatted = '${difference.inMinutes} min';
          } else if (difference.inHours < 24) {
            timeFormatted = '${difference.inHours}h';
          } else if (difference.inDays < 7) {
            timeFormatted = '${difference.inDays}j';
          } else {
            timeFormatted = '1 sem+';
          }
        }
        
        
        bool hasUnread = false;
        final readBy = List<String>.from(lastMessageData['readBy'] ?? []);
        if (lastMessageSenderId != currentUserId && !readBy.contains(currentUserId)) {
          hasUnread = true;
        }
        
        
        DocumentSnapshot? statusDoc;
        try {
          statusDoc = await _firestore.collection('users_status').doc(otherUserId).get();
        } catch (e) {
          print('Erreur lors de la récupération du statut: $e');
        }
        
        final bool isOnline = statusDoc != null && statusDoc.exists
            ? (statusDoc.data() as Map<String, dynamic>)['isOnline'] ?? false
            : false;
        
        chats.add({
          'id': doc.id,
          'name': userData['pseudo'] ?? '${userData['prenom']} ${userData['nom']}',
          'avatar': userData['photo'] ?? '',
          'lastMessage': lastMessageText,
          'time': timeFormatted,
          'hasUnread': hasUnread,
          'userId': otherUserId,
          'isOnline': isOnline,
        });
      }
      
      setState(() {
        _recentChats = chats;
        _isLoadingChats = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des chats: $e');
      setState(() {
        _isLoadingChats = false;
      });
    }
  }
  
  Future<void> _handleFriendRequest(String requestId, bool accept) async {
    try {
      bool success;
      if (accept) {
        success = await _friendshipService.acceptFriendRequest(requestId);
      } else {
        success = await _friendshipService.rejectFriendRequest(requestId);
      }
      
      if (success) {
        setState(() {
          _pendingRequests.removeWhere((request) => request['id'] == requestId);
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(accept ? 'Demande acceptée' : 'Demande rejetée'),
            backgroundColor: accept ? Colors.green : Colors.grey,
          )
        );
        
        
        if (accept) {
          Future.delayed(Duration(seconds: 1), () {
            setState(() {});
            _loadRecentChats();
          });
        }
      }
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
      backgroundColor: Colors.grey[50],
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _loadPendingRequests(),
            _loadRecentChats(),
          ]);
        },
        child: CustomScrollView(
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchBar(),
                  _buildSectionTitle('Amis actifs'),
                  ActiveFriendsList(),
                  
                  _buildSectionTitle('Conversations récentes'),
                  _buildChatsList(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => UserSearchScreen()),
          ).then((_) {
            
            _loadPendingRequests();
          });
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Icon(Icons.person_add),
      ),
    );
  }
  
  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      backgroundColor: Theme.of(context).colorScheme.primary,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'Ma communauté',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.secondary,
                  ],
                ),
              ),
            ),
            Positioned(
              right: -30,
              bottom: -10,
              child: Icon(
                Icons.people,
                size: 100,
                color: Colors.white.withOpacity(0.2),
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: Stack(
            children: [
              Icon(Icons.notifications_none, color: Colors.white),
              if (_pendingRequests.isNotEmpty)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: BoxConstraints(
                      minWidth: 14,
                      minHeight: 14,
                    ),
                    child: Text(
                      _pendingRequests.length.toString(),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => FriendRequestScreen()),
            ).then((_) {
              _loadPendingRequests();
            });
          },
        ),
      ],
    );
  }
  
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => UserSearchScreen()),
          ).then((_) {
            _loadPendingRequests();
          });
        },
        child: GlassmorphicContainer(
          borderRadius: 30,
          blur: 10,
          opacity: 0.05,
          child: Container(
            height: 50,
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  Icons.search,
                  color: Colors.grey[600],
                ),
                SizedBox(width: 12),
                Text(
                  'Rechercher des amis...',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
  
  Widget _buildFriendRequests() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Demandes d\'amitié',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => FriendRequestScreen()),
                  ).then((_) {
                    _loadPendingRequests();
                  });
                },
                child: Text(
                  'Voir tout',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 12),
            itemCount: _pendingRequests.length,
            itemBuilder: (context, index) {
              final request = _pendingRequests[index];
              return _buildRequestCard(request);
            },
          ),
        ),
      ],
    );
  }
  
  Widget _buildRequestCard(Map<String, dynamic> request) {
    return Container(
      width: 160,
      margin: EdgeInsets.symmetric(horizontal: 8),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                backgroundImage: request['photo'].isNotEmpty
                    ? CachedNetworkImageProvider(request['photo'])
                    : null,
                child: request['photo'].isEmpty
                    ? Icon(
                        Icons.person,
                        size: 30,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : null,
              ),
              SizedBox(height: 8),
              Text(
                request['name'],
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _handleFriendRequest(request['id'], false),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        side: BorderSide(color: Colors.grey),
                      ),
                      child: Icon(Icons.close, size: 16, color: Colors.grey[700]),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _handleFriendRequest(request['id'], true),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Icon(Icons.check, size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildChatsList() {
    if (_isLoadingChats) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    if (_recentChats.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey[400]),
              SizedBox(height: 16),
              Text(
                'Aucune conversation récente',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Commencez à discuter avec vos amis',
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return ListView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _recentChats.length,
      itemBuilder: (context, index) {
        final chat = _recentChats[index];
        return _buildChatItem(chat);
      },
    );
  }
  
  Widget _buildChatItem(Map<String, dynamic> chat) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      margin: EdgeInsets.only(bottom: 12),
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
                isOnline: chat['isOnline'],
              ),
            ),
          ).then((_) {
            _loadRecentChats();
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(12.0),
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
                        color: Colors.white,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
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
                            placeholder: (context, url) => Container(color: Colors.grey[300]),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey[300],
                              child: Icon(Icons.person, color: Colors.white),
                            ),
                          )
                        : Container(
                            color: Colors.grey[300],
                            child: Icon(Icons.person, color: Colors.white),
                          ),
                    ),
                  ),
                  if (chat['isOnline'])
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chat['name'],
                      style: TextStyle(
                        fontWeight: chat['hasUnread'] ? FontWeight.bold : FontWeight.normal,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      chat['lastMessage'],
                      style: TextStyle(
                        color: chat['hasUnread'] ? Colors.black87 : Colors.grey[600],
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
                  Text(
                    chat['time'],
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 4),
                  if (chat['hasUnread'])
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
import 'package:djaye/pages/community/friends/friend_profile.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye/utils/mood_emojis.dart';

class ActiveFriendsList extends StatefulWidget {
  final double itemSize;
  final bool showOfflineFriends;
  final int maxItems;
  
  const ActiveFriendsList({
    Key? key,
    this.itemSize = 80,
    this.showOfflineFriends = true,
    this.maxItems = 10,
  }) : super(key: key);

  @override
  State<ActiveFriendsList> createState() => _ActiveFriendsListState();
}

class _ActiveFriendsListState extends State<ActiveFriendsList> with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late AnimationController _animationController;
  
  List<Map<String, dynamic>> _friends = [];
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    
    _loadFriends();
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  Future<void> _loadFriends() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return;
      
      // Récupération des amitiés acceptées
      final friendshipsSnapshot = await _firestore
          .collection('friendships')
          .where('users', arrayContains: currentUserId)
          .where('status', isEqualTo: 'accepted')
          .get();
      
      List<Map<String, dynamic>> friends = [];
      
      for (var doc in friendshipsSnapshot.docs) {
        final data = doc.data();
        final List<String> users = List<String>.from(data['users']);
        
        // Obtenir l'ID de l'ami
        final friendId = users.firstWhere((id) => id != currentUserId);
        
        // Récupération des données de l'ami
        final friendDoc = await _firestore.collection('users').doc(friendId).get();
        if (!friendDoc.exists) continue;
        
        final friendData = friendDoc.data()!;
        final String name = friendData['pseudo'] ?? 
                          '${friendData['prenom']} ${friendData['nom']}';
        final String photoUrl = friendData['photo'] ?? '';
        
        // Récupération du statut en ligne
        DocumentSnapshot? statusDoc;
        try {
          statusDoc = await _firestore.collection('users_status').doc(friendId).get();
        } catch (e) {
          print('Erreur lors de la récupération du statut: $e');
        }
        
        final bool isActive = statusDoc != null && statusDoc.exists
            ? (statusDoc.data() as Map<String, dynamic>)['isOnline'] ?? false
            : false;
        
        // Si on n'affiche pas les amis hors-ligne et que cet ami est hors-ligne, on continue
        if (!widget.showOfflineFriends && !isActive) continue;
        
        final String mood = friendData['mood'] ?? '';
        
        friends.add({
          'id': friendId,
          'name': name,
          'avatar': photoUrl,
          'isActive': isActive,
          'mood': mood,
          'currentPath': friendData['currentActivity'] ?? '',
        });
      }
      
      // Trier la liste: les amis actifs d'abord
      friends.sort((a, b) {
        if (a['isActive'] && !b['isActive']) return -1;
        if (!a['isActive'] && b['isActive']) return 1;
        return a['name'].compareTo(b['name']);
      });
      
      setState(() {
        _friends = friends.take(widget.maxItems).toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des amis: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        height: widget.itemSize + 30,
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    if (_friends.isEmpty) {
      return Container(
        height: widget.itemSize + 30,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.people_outline,
                size: 24,
                color: Colors.grey,
              ),
              SizedBox(height: 8),
              Text(
                'Aucun ami trouvé',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return Container(
      height: widget.itemSize + 30,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _friends.length,
        padding: EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (context, index) {
          final friend = _friends[index];
          return _buildFriendItem(friend);
        },
      ),
    );
  }
  
  Widget _buildFriendItem(Map<String, dynamic> friend) {
    final Color moodColor = Color(MoodUtils.getMoodColor(friend['mood'] ?? ''));
    final String moodEmoji = MoodUtils.getMoodEmoji(friend['mood'] ?? '');
    final bool isActive = friend['isActive'] ?? false;
    final avatarSize = widget.itemSize * 0.7;
    
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FriendProfileScreen(userId: friend['id']),
          ),
        );
      },
      child: Container(
        width: widget.itemSize,
        margin: EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            Stack(
              children: [
                if (isActive)
                  AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Container(
                        height: avatarSize + 6,
                        width: avatarSize + 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(
                            center: Alignment.center,
                            startAngle: 0,
                            endAngle: 3.14 * 2 * _animationController.value,
                            colors: [
                              moodColor.withOpacity(0.1),
                              moodColor.withOpacity(0.8),
                              moodColor.withOpacity(0.1),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                
                Center(
                  child: Container(
                    height: avatarSize,
                    width: avatarSize,
                    margin: EdgeInsets.all(isActive ? 3 : 0),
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
                      borderRadius: BorderRadius.circular(avatarSize / 2),
                      child: friend['avatar'].isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: friend['avatar'],
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[300],
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: Colors.grey[300],
                                child: Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: avatarSize * 0.5,
                                ),
                              ),
                            )
                          : Container(
                              color: Colors.grey[300],
                              child: Icon(
                                Icons.person,
                                color: Colors.white,
                                size: avatarSize * 0.5,
                              ),
                            ),
                    ),
                  ),
                ),
                
                if (isActive && friend['mood'] != null && friend['mood'].isNotEmpty)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: moodColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: moodColor.withOpacity(0.3),
                            blurRadius: 4,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          moodEmoji,
                          style: TextStyle(
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            
            SizedBox(height: 6),
            
            Text(
              friend['name'],
              style: TextStyle(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? Colors.black87 : Colors.grey[600],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            
            SizedBox(height: 2),
            
            if (isActive && friend['mood'] != null && friend['mood'].isNotEmpty)
              Text(
                friend['mood'],
                style: TextStyle(
                  fontSize: 11,
                  color: moodColor,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              )
            else
              Text(
                isActive ? 'En ligne' : 'Hors ligne',
                style: TextStyle(
                  fontSize: 11,
                  color: isActive ? Colors.green[600] : Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}
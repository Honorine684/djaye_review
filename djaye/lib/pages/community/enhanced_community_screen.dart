import 'dart:io';

import 'package:djaye/pages/community/friends/active_friends_list.dart';
import 'package:djaye/pages/community/friends/friend_request_screen.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye/services/friendship/friendship_service.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/pages/community/user_search_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:djaye/pages/chat/chat_page.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:provider/provider.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:djaye/pages/parcours/documentation/detail_historique_parcours.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class EnhancedCommunityScreen extends StatefulWidget {
  const EnhancedCommunityScreen({super.key});

  @override
  _EnhancedCommunityScreenState createState() =>
      _EnhancedCommunityScreenState();
}

class _EnhancedCommunityScreenState extends State<EnhancedCommunityScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FriendshipService _friendshipService = FriendshipService();
  late TabController _tabController;

  List<Map<String, dynamic>> _pendingRequests = [];
  List<Map<String, dynamic>> _recentChats = [];
  List<Map<String, dynamic>> _publicParcours = [];
  bool _isLoadingRequests = true;
  bool _isLoadingChats = true;
  bool _isLoadingParcours = true;
  bool _isLoadingMoreParcours = false;
  bool _hasMoreParcours = true;

  final int _parcoursLimit = 10;
  DocumentSnapshot? _lastParcoursDoc;
  bool _hasFriendsOnline = false;

  @override
  void initState() {
    super.initState();


    Future.delayed(Duration(seconds: 2), () async {
      
      final snapshot = await _firestore.collection('parcours_suivis').get();
      

      int publicCount = 0;
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data['isPublic'] == true) {
          publicCount++;
          
        }
      }

      

      if (publicCount == 0 && snapshot.docs.isNotEmpty) {
        

        
        if (snapshot.docs.isNotEmpty) {
          final docId = snapshot.docs.first.id;
          
          await _firestore
              .collection('parcours_suivis')
              .doc(docId)
              .update({'isPublic': true});
          
        }
      }
    });

    
    _tabController = TabController(length: 2, vsync: this);

    
    _loadPendingRequests();
    
    _loadRecentChats();
    
    _loadPublicParcours();
    
    _checkActiveFriends();
    
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _checkActiveFriends() async {
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) return;

      final friendshipsSnapshot = await _firestore
          .collection('friendships')
          .where('users', arrayContains: currentUserId)
          .where('status', isEqualTo: 'accepted')
          .get();

      if (friendshipsSnapshot.docs.isEmpty) {
        setState(() {
          _hasFriendsOnline = false;
        });
        return;
      }

      bool foundOnlineFriend = false;

      for (var doc in friendshipsSnapshot.docs) {
        final data = doc.data();
        final List<String> users = List<String>.from(data['users']);

        final friendId = users.firstWhere((id) => id != currentUserId);

        final statusDoc =
            await _firestore.collection('users_status').doc(friendId).get();

        if (statusDoc.exists &&
            (statusDoc.data() as Map<String, dynamic>)['isOnline'] == true) {
          foundOnlineFriend = true;
          break;
        }
      }

      setState(() {
        _hasFriendsOnline = foundOnlineFriend;
      });
    } catch (e) {
      
    }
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
        if (lastMessageSenderId != currentUserId &&
            !readBy.contains(currentUserId)) {
          hasUnread = true;
        }

        DocumentSnapshot? statusDoc;
        try {
          statusDoc = await _firestore
              .collection('users_status')
              .doc(otherUserId)
              .get();
        } catch (e) {
          
        }

        final bool isOnline = statusDoc != null && statusDoc.exists
            ? (statusDoc.data() as Map<String, dynamic>)['isOnline'] ?? false
            : false;

        chats.add({
          'id': doc.id,
          'name':
              userData['pseudo'] ?? '${userData['prenom']} ${userData['nom']}',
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
      
      setState(() {
        _isLoadingChats = false;
      });
    }
  }

  Future<void> _loadPublicParcours({bool refresh = false}) async {
    
    if (!refresh && _isLoadingMoreParcours) return;

    setState(() {
      if (refresh) {
        _isLoadingParcours = true;
        _publicParcours = [];
        _lastParcoursDoc = null;
        _hasMoreParcours = true;
      } else {
        _isLoadingMoreParcours = true;
      }
    });

    try {
      
      Query query = _firestore
          .collection('parcours_suivis')
          .where('isPublic', isEqualTo: true)
          .orderBy('dateDebut', descending: true);

      if (_lastParcoursDoc != null && !refresh) {
        query = query.startAfterDocument(_lastParcoursDoc!);
      }

      query = query.limit(_parcoursLimit);
      final parcoursSuivisSnapshot = await query.get();

      if (parcoursSuivisSnapshot.docs.isEmpty) {
        setState(() {
          _hasMoreParcours = false;
          _isLoadingParcours = false;
          _isLoadingMoreParcours = false;
        });
        return;
      }

      _lastParcoursDoc = parcoursSuivisSnapshot.docs.last;
      List<Map<String, dynamic>> newParcours = [];

      for (var doc in parcoursSuivisSnapshot.docs) {
        try {
          final parcoursSuiviData = doc.data() as Map<String, dynamic>;
          final parcoursId = parcoursSuiviData['parcoursId'] as String?;
          final userId = parcoursSuiviData['userId'] as String?;


          if (parcoursId == null || userId == null) {
            continue;
          }

          
          final parcoursSuivi = ParcoursSuivi.fromSnapshot(doc);

          
          final etapesSuiviesSnapshot = await _firestore
              .collection('etapes_suivies')
              .where('parcoursSuiviId', isEqualTo: doc.id)
              .orderBy('ordre')
              .get();


          if (etapesSuiviesSnapshot.docs.isEmpty) {
            continue;
          }

          List<EtapeSuivie> etapesSuivies = etapesSuiviesSnapshot.docs
              .map((e) => EtapeSuivie.fromSnapshot(e))
              .toList();

          
          final userDoc =
              await _firestore.collection('users').doc(userId).get();

          String userName = 'Utilisateur';
          String userPhoto = '';

          if (userDoc.exists) {
            final userData = userDoc.data()!;
            userName = userData['pseudo'] ??
                '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();
            if (userName.isEmpty) userName = 'Utilisateur';
            userPhoto = userData['photo'] ?? '';
          }

          
          String imageUrl = '';
          for (var etape in etapesSuivies) {
            if (etape.medias.isNotEmpty) {
              for (var media in etape.medias) {
                if (media.type == 'image') {
                  imageUrl = media.url;
                  break;
                }
              }
              if (imageUrl.isNotEmpty) break;
            }
          }

          
          newParcours.add({
            'id': doc.id,
            'parcoursSuivi': parcoursSuivi,
            'titre': 'Parcours du ${_formatDate(parcoursSuivi.dateDebut)}',
            'description': parcoursSuivi.commentaire ?? 'Parcours documenté',
            'etapesCompletees': parcoursSuivi.etapesCompletees.length,
            'totalEtapes': etapesSuivies.length,
            'rating': parcoursSuivi.note,
            'imageUrl': imageUrl,
            'userName': userName,
            'userPhoto': userPhoto,
            'dateDebut': parcoursSuivi.dateDebut,
            'dateFin': parcoursSuivi.dateFin,
            'etapesSuivies': etapesSuivies,
          });

        } catch (e) {
          continue;
        }
      }


      if (mounted) {
        setState(() {
          if (refresh) {
            _publicParcours = newParcours;
          } else {
            _publicParcours.addAll(newParcours);
          }
          _isLoadingParcours = false;
          _isLoadingMoreParcours = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingParcours = false;
          _isLoadingMoreParcours = false;
        });
      }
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

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(accept ? 'Demande acceptée' : 'Demande rejetée'),
          backgroundColor: accept ? Colors.green : Colors.grey,
        ));

        if (accept) {
          Future.delayed(Duration(seconds: 1), () {
            setState(() {});
            _loadRecentChats();
            _checkActiveFriends();
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Une erreur est survenue')));
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final bool isDarkMode = themeProvider.isDarkMode;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final backgroundColor = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _buildSimpleAppBar(),
      body: Column(
        children: [
          
          Container(
            color:
                isDarkMode ? DjayeColors.darkSurface : DjayeColors.lightSurface,
            child: TabBar(
              controller: _tabController,
              indicatorColor: DjayeColors.primary,
              indicatorWeight: 3,
              labelColor: DjayeColors.primary,
              unselectedLabelColor:
                  isDarkMode ? Colors.grey[400] : Colors.grey[700],
              tabs: [
                Tab(
                  icon: Icon(Iconsax.global_refresh_outline),
                  text: 'Monde',
                ),
                Tab(
                  icon: Icon(Iconsax.message_2_outline),
                  text: 'Privé',
                ),
              ],
            ),
          ),

          
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                
                _buildPublicParcoursTab(),

                
                _buildPrivateTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 70),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => UserSearchScreen()),
            ).then((_) {
              _loadPendingRequests();
              _checkActiveFriends();
            });
          },
          backgroundColor: primaryColor,
          child: Icon(Icons.person_add, color: Colors.white),
        ),
      ),
    );
  }

  AppBar _buildSimpleAppBar() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return AppBar(
      backgroundColor:
          isDarkMode ? DjayeColors.darkSurface : DjayeColors.lightSurface,
      elevation: 0,
      title: Text(
        'Ma communauté',
        style: TextStyle(
          color: isDarkMode ? DjayeColors.lightText : DjayeColors.darkText,
          fontWeight: FontWeight.bold,
        ),
      ),
      centerTitle: true,
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              
              icon: Icon(Iconsax.profile_2user_outline),
              color: isDarkMode ? DjayeColors.lightText : DjayeColors.darkText,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => FriendRequestScreen()),
                ).then((_) {
                  _loadPendingRequests();
                });
              },
            ),
            if (_pendingRequests.isNotEmpty)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    _pendingRequests.length.toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  
  /*
  Widget _buildSearchBar() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    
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
          opacity: isDarkMode ? 0.1 : 0.05,
          child: Container(
            height: 50,
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  Icons.search,
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                ),
                SizedBox(width: 12),
                Text(
                  'Rechercher des amis...',
                  style: TextStyle(
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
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
  */

  Widget _buildSectionTitle(String title) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: isDarkMode ? DjayeColors.lightText : DjayeColors.darkText,
        ),
      ),
    );
  }

  Widget _buildPrivateTab() {
    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          _loadPendingRequests(),
          _loadRecentChats(),
          _checkActiveFriends(),
        ]);
      },
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            if (_hasFriendsOnline) ...[
              _buildSectionTitle('Amis actifs'),
              ActiveFriendsList(),
            ],

            _buildSectionTitle('Conversations récentes'),
            _buildChatsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildPublicParcoursTab() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    if (_isLoadingParcours && _publicParcours.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
          color: DjayeColors.primary,
        ),
      );
    }

    if (_publicParcours.isEmpty && !_isLoadingParcours) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Iconsax.map_1_outline,
              size: 64,
              color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Aucun parcours public disponible',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.grey[400] : Colors.grey[700],
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Soyez le premier à partager votre parcours !',
              style: TextStyle(
                color: isDarkMode ? Colors.grey[500] : Colors.grey[600],
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _loadPublicParcours(refresh: true),
              icon: Icon(Icons.refresh, size: 18),
              label: Text('Actualiser'),
              style: ElevatedButton.styleFrom(
                backgroundColor: DjayeColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadPublicParcours(refresh: true),
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification scrollInfo) {
          if (scrollInfo is ScrollEndNotification &&
              scrollInfo.metrics.pixels >=
                  scrollInfo.metrics.maxScrollExtent * 0.9 &&
              !_isLoadingMoreParcours &&
              _hasMoreParcours) {
            _loadPublicParcours();
          }
          return true;
        },
        child: ListView.builder(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 80),
          itemCount: _publicParcours.length + (_hasMoreParcours ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _publicParcours.length) {
              return _isLoadingMoreParcours
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(
                          color: DjayeColors.primary,
                        ),
                      ),
                    )
                  : SizedBox.shrink();
            }

            return _buildParcoursCard(_publicParcours[index], index);
          },
        ),
      ),
    );
  }

  Widget _buildParcoursCard(Map<String, dynamic> parcours, int index) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final screenWidth = MediaQuery.of(context).size.width;

    final etapesCompletees = parcours['etapesCompletees'] as int;
    final totalEtapes = parcours['totalEtapes'] as int;
    final progression =
        totalEtapes > 0 ? (etapesCompletees / totalEtapes) : 0.0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailsHistoriqueParcoursPage(
              parcoursSuivi: parcours['parcoursSuivi'],
              parcours: _reconstruireParcours(parcours),
              etapesSuivies: parcours['etapesSuivies'],
            ),
          ),
        );
      },
      child: Card(
        margin: EdgeInsets.only(bottom: 20),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDarkMode
                  ? [Color(0xFF2D2D3A), Color(0xFF1A1A27)]
                  : [Colors.white, Color(0xFFF8F8F8)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              Stack(
                children: [
                  parcours['imageUrl'].isNotEmpty
                      ? Container(
                          height: screenWidth * 0.5,
                          width: double.infinity,
                          child: CachedNetworkImage(
                            imageUrl: parcours['imageUrl'],
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: isDarkMode
                                  ? Colors.grey[800]
                                  : Colors.grey[300],
                              child: Center(child: CircularProgressIndicator()),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: isDarkMode
                                  ? Colors.grey[800]
                                  : Colors.grey[300],
                              child: Icon(Iconsax.map_1_outline,
                                  color: isDarkMode
                                      ? Colors.grey[600]
                                      : Colors.white,
                                  size: 48),
                            ),
                          ),
                        )
                      : Container(
                          height: screenWidth * 0.5,
                          width: double.infinity,
                          color:
                              isDarkMode ? Colors.grey[800] : Colors.grey[300],
                          child: Center(
                            child: Icon(Iconsax.map_1_outline,
                                color: isDarkMode
                                    ? Colors.grey[600]
                                    : Colors.white,
                                size: 48),
                          ),
                        ),
                  Container(
                    height: screenWidth * 0.5,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          parcours['titre'],
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 3,
                                color: Colors.black.withOpacity(0.5),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Iconsax.calendar_1_outline,
                                color: Colors.white, size: 14),
                            SizedBox(width: 4),
                            Text(
                              _formatDate(parcours['dateDebut']),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 12,
                                shadows: [
                                  Shadow(
                                    offset: Offset(0, 1),
                                    blurRadius: 2,
                                    color: Colors.black.withOpacity(0.5),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: DjayeColors.primary.withOpacity(0.2),
                          backgroundImage: parcours['userPhoto'].isNotEmpty
                              ? NetworkImage(parcours['userPhoto'])
                              : null,
                          child: parcours['userPhoto'].isEmpty
                              ? Icon(Icons.person,
                                  color: DjayeColors.primary, size: 16)
                              : null,
                        ),
                        SizedBox(width: 8),
                        Text(
                          parcours['userName'],
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? Colors.white : Colors.black87,
                          ),
                        ),
                        Spacer(),
                        if (parcours['rating'] != null)
                          Row(
                            children: [
                              Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 18,
                              ),
                              SizedBox(width: 2),
                              Text(
                                '${parcours['rating'].toStringAsFixed(1)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isDarkMode
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),

                    SizedBox(height: 12),

                    
                    Text(
                      parcours['description'] ?? 'Aucune description',
                      style: TextStyle(
                        color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    SizedBox(height: 16),

                    
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$etapesCompletees/$totalEtapes étapes',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: isDarkMode
                                    ? Colors.grey[300]
                                    : Colors.grey[700],
                              ),
                            ),
                            Text(
                              '${(progression * 100).toStringAsFixed(0)}%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: isDarkMode
                                    ? Colors.grey[300]
                                    : Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: progression,
                            backgroundColor: isDarkMode
                                ? Colors.grey[800]
                                : Colors.grey[300],
                            color: DjayeColors.primary,
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ).animate().fadeIn(duration: 300.ms).slideY(
            begin: 0.2,
            end: 0,
            delay: (50 * index).ms,
            duration: 400.ms,
            curve: Curves.easeOutQuad,
          ),
    );
  }

  Parcours _reconstruireParcours(Map<String, dynamic> parcoursMap) {
    final etapesSuivies = parcoursMap['etapesSuivies'] as List<EtapeSuivie>;

    
    etapesSuivies.sort((a, b) => a.ordre.compareTo(b.ordre));

    
    List<ParcoursEtape> etapes = [];
    for (var etapeSuivie in etapesSuivies) {
      final etape = ParcoursEtape(
        id: etapeSuivie.parcoursEtapeId,
        titre: etapeSuivie.titre,
        description: etapeSuivie.description,
        lieu: etapeSuivie.lieu,
        adresse: etapeSuivie.adresse,
        latitude: etapeSuivie.latitude,
        longitude: etapeSuivie.longitude,
        prix: etapeSuivie.prix,
        heure: etapeSuivie.heure,
        imageUrl: etapeSuivie.imageUrl,
        tags: etapeSuivie.tags,
        icon: etapeSuivie.icon,
      );
      etapes.add(etape);
    }

    return Parcours(
      id: parcoursMap['parcoursSuivi'].parcoursId,
      titre: parcoursMap['titre'],
      description: parcoursMap['description'] ?? 'Parcours documenté',
      budgetTotal: 0,
      createdAt: parcoursMap['dateDebut'].toString(),
      etapes: etapes,
      moodTag: null,
      moodColor: null,
    );
  }

  Widget _buildChatsList() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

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
              Icon(Iconsax.message_2_outline,
                  size: 48,
                  color: isDarkMode ? Colors.grey[600] : Colors.grey[400]),
              SizedBox(height: 16),
              Text(
                'Aucune conversation récente',
                style: TextStyle(
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Commencez à discuter avec vos amis',
                style: TextStyle(
                  color: isDarkMode ? Colors.grey[600] : Colors.grey[500],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    double listHeight = MediaQuery.of(context).size.height * 0.5;

    return Container(
      height: listHeight,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _recentChats.length,
        itemBuilder: (context, index) {
          final chat = _recentChats[index];
          return _buildChatItem(chat);
        },
      ),
    );
  }

  Widget _buildChatItem(Map<String, dynamic> chat) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 2,
      color: isDarkMode ? DjayeColors.darkSurface : DjayeColors.lightSurface,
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
                        color: isDarkMode
                            ? DjayeColors.darkBackground
                            : Colors.white,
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
                              placeholder: (context, url) => Container(
                                  color: isDarkMode
                                      ? Colors.grey[800]
                                      : Colors.grey[300]),
                              errorWidget: (context, url, error) => Container(
                                color: isDarkMode
                                    ? Colors.grey[800]
                                    : Colors.grey[300],
                                child: Icon(Icons.person,
                                    color: isDarkMode
                                        ? Colors.grey[600]
                                        : Colors.white),
                              ),
                            )
                          : Container(
                              color: isDarkMode
                                  ? Colors.grey[800]
                                  : Colors.grey[300],
                              child: Icon(Icons.person,
                                  color: isDarkMode
                                      ? Colors.grey[600]
                                      : Colors.white),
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
                            color: isDarkMode
                                ? DjayeColors.darkBackground
                                : Colors.white,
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
                        fontWeight: chat['hasUnread']
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 16,
                        color: isDarkMode
                            ? DjayeColors.lightText
                            : DjayeColors.darkText,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      chat['lastMessage'],
                      style: TextStyle(
                        color: chat['hasUnread']
                            ? (isDarkMode
                                ? DjayeColors.lightText
                                : DjayeColors.darkText)
                            : (isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[600]),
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    chat['time'],
                    style: TextStyle(
                      fontSize: 12,
                      color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 4),
                  if (chat['hasUnread'])
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: primaryColor,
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

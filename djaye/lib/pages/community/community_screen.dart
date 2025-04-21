import 'package:djaye/pages/community/active_user_tooltip.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({Key? key}) : super(key: key);

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late TextEditingController _searchController;
  
  
  final List<Map<String, dynamic>> followedUsers = [
    {
      'name': 'Dianne',
      'age': 19,
      'avatar': 'https://randomuser.me/api/portraits/women/44.jpg',
      'isActive': true,
      'currentPath': 'Visite du Musée',
      'mood': 'Curieux',
    },
    {
      'name': 'Jane',
      'age': 21,
      'avatar': 'https://randomuser.me/api/portraits/women/65.jpg',
      'isActive': false,
      'currentPath': null,
    },
    {
      'name': 'Betty',
      'age': 24,
      'avatar': 'https://randomuser.me/api/portraits/women/17.jpg',
      'isActive': true,
      'currentPath': 'Déjeuner au Privilège',
      'mood': 'Gourmand',
    },
    {
      'name': 'Sarah',
      'age': 22,
      'avatar': 'https://randomuser.me/api/portraits/women/32.jpg',
      'isActive': false,
      'currentPath': null,
    },
    {
      'name': 'Julie',
      'age': 21,
      'avatar': 'https://randomuser.me/api/portraits/women/2.jpg',
      'isActive': true,
      'currentPath': 'Plage Obama',
      'mood': 'Joyeux',
    },
    {
      'name': 'Regina',
      'age': 23,
      'avatar': 'https://randomuser.me/api/portraits/women/91.jpg',
      'isActive': false,
      'currentPath': null,
    },
  ];
  
  // Données simulées pour les chats récents
  final List<Map<String, dynamic>> recentChats = [
    {
      'name': 'Peggie',
      'age': 23,
      'avatar': 'https://randomuser.me/api/portraits/women/67.jpg',
      'lastMessage': 'Ça me semble super fun ! Veux-tu que...',
      'time': '5 mins',
      'hasUnread': true,
    },
    {
      'name': 'Eve',
      'age': 22,
      'avatar': 'https://randomuser.me/api/portraits/women/54.jpg',
      'lastMessage': 'Je vais bien ! Merci',
      'time': '38 mins',
      'hasUnread': false,
    },
    {
      'name': 'Sofi',
      'age': 26,
      'avatar': 'https://randomuser.me/api/portraits/women/37.jpg',
      'lastMessage': 'Oui, ça me va ! À bientôt !',
      'time': '2 hrs',
      'hasUnread': true,
    },
    {
      'name': 'Rachel',
      'age': 23,
      'avatar': 'https://randomuser.me/api/portraits/women/79.jpg',
      'lastMessage': 'Super !',
      'time': '8 hrs',
      'hasUnread': false,
    },
    {
      'name': 'Roberta',
      'age': 25,
      'avatar': 'https://randomuser.me/api/portraits/women/45.jpg',
      'lastMessage': 'Comment ça va ?',
      'time': '2 days',
      'hasUnread': false,
    },
    {
      'name': 'Rosella',
      'age': 21,
      'avatar': 'https://randomuser.me/api/portraits/women/26.jpg',
      'lastMessage': 'Demain peut-être ?',
      'time': 'Last week',
      'hasUnread': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildFollowedUsersSection(),
            _buildSearchBar(),
            _buildChatHeader(),
            Expanded(child: _buildChatList()),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.primary.withOpacity(0.08),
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
              color: Theme.of(context).colorScheme.primary,
              letterSpacing: 1.2,
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.notifications_none_rounded,
              color: Theme.of(context).colorScheme.primary,
              size: 26,
            ),
            onPressed: () {
              // Ouvrir les notifications
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFollowedUsersSection() {
    return Container(
      height: 138,
      padding: EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
       /*  gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Theme.of(context).colorScheme.primary.withOpacity(0.08),
            Colors.transparent
            // Theme.of(context).colorScheme.primary.withOpacity(0.05),
          ],
        ), */
      ),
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
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.fromLTRB(12,12,12,0),
              itemCount: followedUsers.length,
              itemBuilder: (context, index) {
                final user = followedUsers[index];
                
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ActiveUserWidget(
                    user: user,
                    animationController: _animationController,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Rechercher un ami...',
          hintStyle: TextStyle(
            color: Colors.grey[400], 
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Icon(
            Icons.search, 
            color: Theme.of(context).colorScheme.primary,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    setState(() {
                      _searchController.clear();
                    });
                  },
                  child: Icon(
                    Icons.clear, 
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
        onChanged: (value) {
          setState(() {});
        },
      ),
    );
  }

  Widget _buildChatHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              /* Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.secondary,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.chat_bubble_outline,
                  color: Colors.white,
                  size: 16,
                ),
              ), */
              SizedBox(width: 10),
              Text(
                'Messages',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: () {
              
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.secondary,
              padding: EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              'Voir tout',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatList() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 16),
      itemCount: recentChats.length,
      itemBuilder: (context, index) {
        final chat = recentChats[index];
        
        return Container(
          margin: EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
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
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Chat avec ${chat['name']}')),
                );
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
                            child: CachedNetworkImage(
                              imageUrl: chat['avatar'],
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(color: Colors.grey[200]),
                              errorWidget: (context, url, error) => Icon(Icons.error),
                            ),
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
                                color: Theme.of(context).colorScheme.secondary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context).colorScheme.secondary.withOpacity(0.3),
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
                    
                    
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${chat['name']}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(width: 4),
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
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            chat['time'],
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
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
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            spreadRadius: 0,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.home_outlined, false),
          _buildNavItem(Icons.favorite_border, false),
          _buildNavItem(Icons.chat_bubble_outline, true),
          _buildNavItem(Icons.person_outline, false),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, bool isActive) {
    final Color activeColor = Theme.of(context).colorScheme.primary;
    final Color inactiveColor = Colors.grey.shade400;
    
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? activeColor.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: IconButton(
        icon: Icon(
          icon,
          color: isActive ? activeColor : inactiveColor,
          size: 26,
        ),
        onPressed: () {
          
        },
      ),
    );
  }
}
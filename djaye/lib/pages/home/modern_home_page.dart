import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'glassmorphic_icon.dart';

class ModernHomePage extends StatefulWidget {
  const ModernHomePage({Key? key}) : super(key: key);

  @override
  State<ModernHomePage> createState() => _ModernHomePageState();
}

class _ModernHomePageState extends State<ModernHomePage> {
  int _activePromoIndex = 0;
  String _selectedCategory = '';

  
  final List<Map<String, dynamic>> _categories = [
    {
      'name': 'Restaurants',
      'icon': IonIcons.restaurant,
      'colors': [Color(0xFFFF5E7A), Color(0xFFFF9945)],
    },
    {
      'name': 'Bars',
      'icon': IonIcons.beer,
      'colors': [Color(0xFF36D1DC), Color(0xFF5B86E5)],
    },
    {
      'name': 'Plages',
      'icon': Icons.beach_access,
      'colors': [Color(0xFF00C9FF), Color(0xFF92FE9D)],
    },
    {
      'name': 'Musées',
      'icon': Icons.museum_outlined,
      'colors': [Color(0xFFB721FF), Color(0xFF21D4FD)],
    },
    {
      'name': 'Parcs',
      'icon': Icons.park,
      'colors': [Color(0xFF56AB2F), Color(0xFFA8E063)],
    },
    {
      'name': 'Hôtels',
      'icon': IonIcons.bed,
      'colors': [Color(0xFFFF8008), Color(0xFFFFC837)],
    },
    {
      'name': 'Sports',
      'icon': IonIcons.american_football,
      'colors': [Color(0xFFBC4E9C), Color(0xFFF80759)],
    },
    {
      'name': 'Shopping',
      'icon': Icons.shopping_bag,
      'colors': [Color(0xFF396AFC), Color(0xFF2948FF)],
    },
  ];

  final List<Map<String, dynamic>> _promotions = [
    {
      'title': 'Concert Blackpink',
      'location': '123 Main Street, Cotonou',
      'date': 'Mai 18',
      'price': '27,230 FCFA',
      'imageUrl': 'https://i.imgur.com/JW9D9HC.jpg',
      'type': 'event',
      'discount': '-20%'
    },
    {
      'title': 'Restaurant Le Privilège',
      'location': '45 Boulevard de la Marina, Cotonou',
      'date': 'Mai 19',
      'price': '5,000 FCFA',
      'imageUrl': 'https://i.imgur.com/AKYNHTZ.jpg',
      'type': 'place',
      'discount': '-15%'
    },
    {
      'title': 'Visite du Musée Zinsou',
      'location': '23 Rue des Arts, Cotonou',
      'date': 'Mai 20',
      'price': '1,200 FCFA',
      'imageUrl': 'https://i.imgur.com/6dXtDxC.jpg',
      'type': 'place',
      'discount': 'Nouveau'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF6C4BFB),
              Color(0xFF8B5CF6),
              Color(0xFFE94D97),
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAppBar(),
                _buildSearchBar(),
                _buildCategoriesRow(),
                _buildPromotionCarousel(),
                _buildPopularEvents(),
                SizedBox(height: 80), //
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Color(0xFF6C4BFB),
        child: Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ParcoursCreationPage()),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              GlassmorphicContainer(
                width: 40,
                height: 40,
                borderRadius: 20,
                blur: 10,
                opacity: 0.1,
                child: Icon(
                  BoxIcons.bx_menu,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back!',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    'Christian Johnson',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GlassmorphicContainer(
            width: 40,
            height: 40,
            borderRadius: 20,
            blur: 10,
            opacity: 0.1,
            child: Icon(
              BoxIcons.bx_bell,
              color: Colors.white,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: GlassmorphicContainer(
              height: 48,
              borderRadius: 24,
              blur: 10,
              opacity: 0.1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    Icon(
                      BoxIcons.bx_search,
                      color: Colors.white,
                      size: 20,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Search...',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 8),
          GlassmorphicContainer(
            width: 48,
            height: 48,
            borderRadius: 24,
            blur: 10,
            opacity: 0.1,
            child: Icon(
              BoxIcons.bx_slider,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesRow() {
    return Container(
      height: 90,
      margin: EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 10),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          return Container(
            margin: EdgeInsets.symmetric(horizontal: 6),
            width: 65, 
            child: GlassmorphicIconV2(
              icon: category['icon'],
              label: category['name'],
              colors: category['colors'],
              size: 55, 
              onTap: () {
                setState(() {
                  _selectedCategory = category['name'];
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Catégorie ${category['name']} sélectionnée'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildPromotionCarousel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nouveautés & Promotions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                'Voir tout',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        CarouselSlider.builder(
          itemCount: _promotions.length,
          options: CarouselOptions(
            height: 200,
            viewportFraction: 0.9,
            enlargeCenterPage: true,
            enableInfiniteScroll: true,
            onPageChanged: (index, reason) {
              setState(() {
                _activePromoIndex = index;
              });
            },
          ),
          itemBuilder: (context, index, realIndex) {
            return _buildPromoCard(_promotions[index]);
          },
        ),
        SizedBox(height: 12),
        Center(
          child: AnimatedSmoothIndicator(
            activeIndex: _activePromoIndex,
            count: _promotions.length,
            effect: ExpandingDotsEffect(
              dotHeight: 8,
              dotWidth: 8,
              activeDotColor: Colors.white,
              dotColor: Colors.white.withOpacity(0.4),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPromoCard(Map<String, dynamic> promo) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 5),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
              image: DecorationImage(
                image: NetworkImage(promo['imageUrl']),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  Colors.black.withOpacity(0.3),
                  BlendMode.darken,
                ),
              ),
            ),
            child: Stack(
              children: [
                
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: promo['discount'].contains('%') 
                          ? Color(0xFFFF4081) 
                          : Color(0xFF6C4BFB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      promo['date'],
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      BoxIcons.bx_heart,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
                
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.8),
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
                              promo['title'],
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  BoxIcons.bx_map,
                                  color: Colors.white.withOpacity(0.8),
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  promo['location'],
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: promo['discount'].contains('%') 
                                ? Color(0xFFFF4081).withOpacity(0.8) 
                                : Color(0xFF6C4BFB).withOpacity(0.8),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            promo['price'],
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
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

  Widget _buildPopularEvents() {
    
    final List<Map<String, dynamic>> popularEvents = [
      {
        'title': 'Concert Davido',
        'location': 'Stade de l\'Amitié, Cotonou',
        'date': 'Jun 25',
        'price': '15,000 FCFA',
        'imageUrl': 'https://i.imgur.com/6UxsK2f.jpg',
        'participants': 22,
      },
      {
        'title': 'Festival FITHEB',
        'location': 'Palais des Congrès, Cotonou',
        'date': 'Jul 05',
        'price': '3,500 FCFA',
        'imageUrl': 'https://i.imgur.com/1Q4YhZo.jpg',
        'participants': 15,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Événements populaires',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                'Voir tout',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        
        ListView.builder(
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: popularEvents.length,
          itemBuilder: (context, index) {
            final event = popularEvents[index];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          height: 120,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                            image: DecorationImage(
                              image: NetworkImage(event['imageUrl']),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                top: 12,
                                left: 12,
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFFF4081),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    event['date'],
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Container(
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.3),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    BoxIcons.bx_heart,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event['title'],
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        BoxIcons.bx_map,
                                        color: Colors.white.withOpacity(0.8),
                                        size: 14,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        event['location'],
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.8),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Text(
                                event['price'],
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          color: Colors.white.withOpacity(0.2),
                          height: 1,
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              // Avatars des participants
                              Container(
                                width: 60,
                                height: 24,
                                child: Stack(
                                  children: [
                                    ...List.generate(3, (i) => 
                                      Positioned(
                                        left: i * 18.0,
                                        child: Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 1.5,
                                            ),
                                            color: Color(0xFF6C4BFB),
                                          ),
                                          child: Center(
                                            child: Text(
                                              String.fromCharCode(65 + i),
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                '+${event['participants']}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 14,
                                ),
                              ),
                              Spacer(),
                              ElevatedButton(
                                onPressed: () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFF6C4BFB),
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                child: Text('Join Now'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: BottomNavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.white.withOpacity(0.5),
            showSelectedLabels: false,
            showUnselectedLabels: false,
            currentIndex: 0,
            items: [
              BottomNavigationBarItem(
                icon: Icon(BoxIcons.bx_home),
                activeIcon: Icon(BoxIcons.bxs_home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(BoxIcons.bx_calendar),
                activeIcon: Icon(BoxIcons.bxs_calendar),
                label: 'Schedule',
              ),
              BottomNavigationBarItem(
                icon: Icon(BoxIcons.bx_chat),
                activeIcon: Icon(BoxIcons.bxs_chat),
                label: 'Chat',
              ),
              BottomNavigationBarItem(
                icon: Icon(BoxIcons.bx_user),
                activeIcon: Icon(BoxIcons.bxs_user),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

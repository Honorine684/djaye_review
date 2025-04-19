import 'package:djaye/pages/mood/mood_widget.dart';
import 'package:djaye/pages/parcours/parcours_home_widget.dart';
import 'package:djaye/pages/parcours/parcours_voice_request.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:icons_plus/icons_plus.dart';

class ParcoursMainPage extends StatefulWidget {
  const ParcoursMainPage({Key? key}) : super(key: key);

  @override
  _ParcoursMainPageState createState() => _ParcoursMainPageState();
}

class _ParcoursMainPageState extends State<ParcoursMainPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showVoiceRequest = false;
  String? _voiceRequest;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  void _toggleVoiceRequest() {
    setState(() {
      _showVoiceRequest = !_showVoiceRequest;
      _voiceRequest = null;
    });
  }
  
  void _onVoiceRequestComplete(String request) {
    setState(() {
      _voiceRequest = request;
      // Après un délai, rediriger vers la page de création avec le texte pré-rempli
      Future.delayed(Duration(seconds: 1), () {
        if (mounted && _voiceRequest != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ParcoursCreationPage(),
            ),
          ).then((_) {
            if (mounted) {
              setState(() {
                _showVoiceRequest = false;
                _voiceRequest = null;
              });
            }
          });
        }
      });
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _showVoiceRequest 
          ? _buildVoiceRequestScreen()
          : _buildMainContent(),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }
  
  Widget _buildMainContent() {
    return SafeArea(
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverToBoxAdapter(
              child: _buildHeader(),
            ),
            SliverPersistentHeader(
              delegate: _TabBarDelegate(
                TabBar(
                  controller: _tabController,
                  labelColor: DjayeColors.primary,
                  unselectedLabelColor: Colors.grey[600],
                  indicatorColor: DjayeColors.primary,
                  indicatorWeight: 3,
                  indicatorSize: TabBarIndicatorSize.label,
                  tabs: [
                    Tab(text: 'Parcours'),
                    Tab(text: 'Mes réservations'),
                  ],
                ),
              ),
              pinned: true,
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            // Onglet Parcours
            ListView(
              children: [
                ParcoursSuggestionsWidget(),
                SizedBox(height: 16),
                _buildCategorySection(),
                SizedBox(height: 24),
              ],
            ),
            
            // Onglet Réservations
            _buildReservationsTab(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            DjayeColors.primary,
            DjayeColors.secondary,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Planifiez votre journée idéale',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Des parcours personnalisés selon vos envies',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              CurrentMoodWidget(size: 60),
            ],
          ),
          SizedBox(height: 24),
          
          // Barre de recherche
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ParcoursCreationPage(),
                ),
              );
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.search,
                    color: Colors.white,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Que souhaitez-vous faire aujourd\'hui ?',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
        ],
      ),
    );
  }
  
  Widget _buildCategorySection() {
    final categories = [
      {'icon': Iconsax.receipt_1_bold, 'name': 'Restaurants'},
      {'icon': Icons.beach_access_outlined, 'name': 'Plages'},
      {'icon': Icons.museum_outlined, 'name': 'Culture'},
      {'icon': Icons.nightlife_outlined, 'name': 'Sorties'},
      {'icon': Icons.shopping_bag_outlined, 'name': 'Shopping'},
      {'icon': Icons.nature_people_outlined, 'name': 'Nature'},
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'Explorer par catégorie',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(height: 16),
        SizedBox(
          height: 100,
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 8),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              return _buildCategoryItem(
                icon: categories[index]['icon'] as IconData,
                name: categories[index]['name'] as String,
                index: index,
              );
            },
          ),
        ),
      ],
    );
  }
  
  Widget _buildCategoryItem({
    required IconData icon,
    required String name,
    required int index,
  }) {
    return Container(
      width: 80,
      margin: EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  DjayeColors.primary.withOpacity(0.7),
                  DjayeColors.secondary.withOpacity(0.7),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 30,
            ),
          ),
          SizedBox(height: 8),
          Text(
            name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ).animate().fadeIn(
      delay: Duration(milliseconds: 100 * index),
      duration: 300.ms,
    ).slideY(
      begin: 0.3,
      end: 0,
      delay: Duration(milliseconds: 100 * index),
      duration: 300.ms,
      curve: Curves.easeOutQuad,
    );
  }
  
  Widget _buildReservationsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bookmark_border,
            size: 80,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            'Aucune réservation en cours',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Vos réservations de parcours apparaîtront ici',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            icon: Icon(Icons.add),
            label: Text('Créer un parcours'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ParcoursCreationPage(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: DjayeColors.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildVoiceRequestScreen() {
    return SafeArea(
      child: Stack(
        children: [
          // Fond avec gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white,
                  DjayeColors.lightBackground,
                ],
              ),
            ),
          ),
          
          // Contenu
          SingleChildScrollView(
            child: Column(
              children: [
                // Bouton de fermeture
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: IconButton(
                      icon: Icon(Icons.close),
                      onPressed: _toggleVoiceRequest,
                    ),
                  ),
                ),
                
                // Widget de requête vocale
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: ParcoursVoiceRequestWidget(
                    onRequestComplete: _onVoiceRequestComplete,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFloatingActionButton() {
    return FloatingActionButton(
      onPressed: _toggleVoiceRequest,
      backgroundColor: _showVoiceRequest ? Colors.grey[300] : DjayeColors.primary,
      foregroundColor: _showVoiceRequest ? Colors.black87 : Colors.white,
      child: Icon(
        _showVoiceRequest ? Icons.close : Icons.mic,
      ),
      elevation: 4,
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  
  _TabBarDelegate(this.tabBar);
  
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }
  
  @override
  double get maxExtent => tabBar.preferredSize.height;
  
  @override
  double get minExtent => tabBar.preferredSize.height;
  
  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) {
    return tabBar != oldDelegate.tabBar;
  }
}
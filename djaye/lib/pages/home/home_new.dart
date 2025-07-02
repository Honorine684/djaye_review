import 'dart:convert';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/components/simple_notification_badge.dart';
import 'package:djaye/pages/common/search_results_screen.dart';
import 'package:djaye/pages/detail/event/page_detail_evenement.dart';
import 'package:djaye/pages/detail/place/place_detail_screen.dart';
import 'package:djaye/pages/notification/notification_screen.dart';
import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'package:djaye/pages/see_more/list_from_home.dart';
import 'package:djaye/services/home/home_service.dart';
import 'package:djaye/services/location/location_cache_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:http/http.dart' as http;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final HomeService _homeService = HomeService();
  final PageController _promoController = PageController();
  final TextEditingController _searchController = TextEditingController();

  int _currentPromoIndex = 0;
  String _userName = 'Utilisateur';
  String _userPhoto = '';
  String _userLocation = 'Chargement...';
  Position? _userPosition;
  bool _locationPermissionGranted = false;
  bool _isLoadingLocation = false;

  String _selectedFilter = 'Tout';
  final List<String> _filters = ['Tout', 'Populaire', 'Nouveauté'];

  bool _isLoadingPromotions = true;
  bool _isLoadingEvents = true;
  bool _isLoadingNearby = true;
  bool _isLoadingPlaces = true;

  List<Map<String, dynamic>> _promotions = [];
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _nearbyPlaces = [];
  List<Map<String, dynamic>> _filteredPlaces = [];

  @override
  void initState() {
    super.initState();
    _loadData();
    Future.delayed(Duration(seconds: 5), () {
      _autoScrollPromo();
    });
  }

  Future<void> _loadData() async {
    _loadUserInfo();
    _loadPromotions();
    _loadEvents();
    _loadNearbyPlaces();
    _loadFilteredPlaces();
  }

  Future<void> _loadFilteredPlaces() async {
    setState(() => _isLoadingPlaces = true);

    try {
      List<Map<String, dynamic>> places = [];

      switch (_selectedFilter) {
        case 'Populaire':
          places = await _homeService.getTrendingPlaces();
          break;
        case 'Nouveauté':
          places = await _homeService.getNewPlaces();
          break;
        default:
          places = await _homeService.getAllTrendingPlaces();
      }

      if (mounted) {
        setState(() {
          _filteredPlaces = places;
          _isLoadingPlaces = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des lieux filtrés: $e');
      if (mounted) {
        setState(() => _isLoadingPlaces = false);
      }
    }
  }

  @override
  void dispose() {
    _promoController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Color(0xFF0F0B16) : Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: size.height * 0.12,
            collapsedHeight: 12,
            floating: false,
            toolbarHeight: 0,
            pinned: true,
            backgroundColor: isDark ? Color(0xFF1A1625) : Colors.white,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: _buildModernAppBar(context),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? Color(0xFF1A1625) : Colors.white,
                /* borderRadius: BorderRadius.only(
                    bottomLeft: const Radius.circular(18),
                    bottomRight: const Radius.circular(18)), */
              ),
              padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: _buildSearchBar(context),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                _buildPromotionsSection(context),
                _buildEventsSection(context),
                if (_locationPermissionGranted && _nearbyPlaces.isNotEmpty)
                  _buildNearbySection(context),
                _buildFilteredSection(context),
                SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernAppBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 10,
        left: 16,
        right: 16,
        bottom: 10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark ? Color(0xFF1A1625) : Colors.white,
            ),
            padding: EdgeInsets.all(0),
            child: ClipOval(
              child: _userPhoto.isNotEmpty
                  ? Image.network(
                      _userPhoto,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildDefaultAvatar(isDark),
                    )
                  : _buildDefaultAvatar(isDark),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Hey, $_userName',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Color(0xFF1D1D1D),
                  ),
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      _locationPermissionGranted
                          ? Iconsax.location_outline
                          // : Icons.explore_rounded,
                          : FontAwesome.compass,
                      size: 14,
                      // color: Color(0xFFF24570),
                      color: isDark ? Colors.white : Color(0xFFF24570),
                    ),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _userLocation,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? Colors.white70 : Color(0xFF757575),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          CustomNotificationBadge(
            badgeColor: Color(0xFFF24570),
            size: 16,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: Icon(
                  Iconsax.notification_bing_outline,
                  color: isDark ? Colors.white : Color(0xFF1D1D1D),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NotificationsScreen(),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ParcoursCreationPage(),
          ),
        );
      },
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white10 : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(width: 16),
            Icon(
              Iconsax.search_normal_1_outline,
              color: isDark ? Colors.white60 : Color(0xFF757575),
              size: 18,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Rechercher un lieu, un événement...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? Colors.white60 : Color(0xFF757575),
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromotionsSection(BuildContext context) {
    if (_isLoadingPromotions || _promotions.isEmpty) {
      return SizedBox.shrink();
    }

    final size = MediaQuery.of(context).size;

    return Container(
      margin: EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Offres spéciales 🎁', onSeeAll: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => GenericListScreen(
                  title: 'Promotions',
                  items: _promotions,
                  type: 'place',
                  loadMoreFunction: () => _homeService.getAllPromotions(),
                ),
              ),
            );
          }),
          SizedBox(height: 14),
          Container(
            height: size.height * 0.22,
            child: PageView.builder(
              controller: _promoController,
              itemCount: _promotions.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPromoIndex = index;
                });
              },
              itemBuilder: (context, index) {
                return _buildModernPromoCard(context, _promotions[index]);
              },
            ),
          ),
          SizedBox(height: 12),
          _buildPageIndicator(),
        ],
      ),
    );
  }

  Widget _buildModernPromoCard(
      BuildContext context, Map<String, dynamic> promo) {
    final size = MediaQuery.of(context).size;
    // final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PlaceDetailScreen(placeId: promo['placeId']),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16),
        height: size.height * 0.22,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          image: DecorationImage(
            image: NetworkImage(promo['image']),
            fit: BoxFit.cover,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    Colors.black.withOpacity(0.2),
                    Colors.black.withOpacity(0.8),
                  ],
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.4),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Temps limité',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Offre spéciale',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Flexible(
                                  flex: 0,
                                  child: Text(
                                    _getPromoPrefix(promo['remiseType']),
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    _formatPromoValue(promo['remiseValue'],
                                        promo['remiseType']),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Icon(
                                    Icons.store_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    promo['placeName'],
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12),
                      Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: Color(0xFFFDB022),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Obtenir',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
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
    );
  }

  String _formatPromoValue(dynamic value, String? type) {
    if (type == null) return value.toString();

    switch (type) {
      case 'percentage':
        return '-$value%';
      case 'fixed':
        return '$value F';
      case 'x,y':
        List<String> parts = value.toString().split(',');
        if (parts.length >= 2) {
          return '${parts[0]}+${parts[1]}';
        }
        return value.toString();
      default:
        return value.toString();
    }
  }

  String _getPromoPrefix(String? type) {
    if (type == null) return 'Économisez ';

    switch (type) {
      case 'percentage':
        return 'Jusqu\'à ';
      case 'fixed':
        return 'Économisez ';
      case 'x,y':
        // return 'Profitez du ';
        return '';
      default:
        return 'Économisez ';
    }
  }

  Widget _buildEventsSection(BuildContext context) {
    if (_isLoadingEvents || _events.isEmpty) {
      return SizedBox.shrink();
    }
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      margin: EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Événements à venir 🔥', onSeeAll: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => GenericListScreen(
                  title: 'Événements',
                  items: _events,
                  type: 'event',
                  loadMoreFunction: () => _homeService.getAllEvents(),
                ),
              ),
            );
          }),
          SizedBox(height: 16),
          Container(
            height: 300,
            child: _events.length == 1
                ? Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    child: SizedBox(
                      width: screenWidth * 0.9,
                      child: _buildEventCard(context, _events.first,
                          isSingle: true),
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    itemCount: _events.length,
                    itemBuilder: (context, index) {
                      final event = _events[index];
                      return _buildEventCard(context, event, isSingle: false);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, Map<String, dynamic> event,
      {required bool isSingle}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PageDetailEvenement(evenementId: event['id']),
          ),
        );
      },
      child: Container(
        width: isSingle ? null : 280,
        margin: EdgeInsets.only(right: isSingle ? 0 : 16),
        child: Stack(
          children: [
            // Carte principale
            Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image avec overlay gradient
                  Padding(
                    padding: const EdgeInsets.fromLTRB(9, 9, 9, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16), // Radius complet
                      child: Container(
                        height: 180,
                        decoration: BoxDecoration(
                          image: event['image'] != null &&
                                  event['image'].isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(event['image']),
                                  fit: BoxFit.cover,
                                )
                              : null,
                          color:
                              event['image'] == null || event['image'].isEmpty
                                  ? (isDark ? Colors.white10 : Colors.grey[200])
                                  : null,
                        ),
                        child:
                            event['image'] != null && event['image'].isNotEmpty
                                ? Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withOpacity(0.3),
                                        ],
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Icon(
                                      Icons.event,
                                      size: 48,
                                      color: isDark
                                          ? Colors.white30
                                          : Colors.grey[400],
                                    ),
                                  ),
                      ),
                    ),
                  ),
                  // Contenu
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Titre et prix
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event['name'] ?? '',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.white
                                          : Color(0xFF1A1A1A),
                                      height: 1.2,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 6),
                                  // Date et heure
                                  Row(
                                    children: [
                                      Icon(
                                        Iconsax.calendar_1_outline,
                                        size: 14,
                                        color: isDark
                                            ? Colors.white60
                                            : Color(0xFF666666),
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        _formatEventDate(event['date']),
                                        // event['date'] ?? 'Date à venir',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.white60
                                              : Color(0xFF666666),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Badge prix
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: (event['priceValue'] ?? 0) == 0
                                    ? Color(0xFF4CAF50).withOpacity(0.1)
                                    : Color(0xFFF24570).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                event['price'] ?? 'Gratuit',
                                style: TextStyle(
                                  color: (event['priceValue'] ?? 0) == 0
                                      ? Color(0xFF4CAF50)
                                      : Color(0xFFF24570),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        // Lieu
                        Row(
                          children: [
                            Icon(
                              Iconsax.location_outline,
                              size: 14,
                              color:
                                  isDark ? Colors.white60 : Color(0xFF666666),
                            ),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                event['location'] ?? 'À définir',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white60
                                      : Color(0xFF666666),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        // Rating si disponible
                        if (event['rating'] != null) ...[
                          SizedBox(height: 8),
                          Row(
                            children: [
                              ...List.generate(5, (index) {
                                return Icon(
                                  index < (event['rating'] ?? 0).round()
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 14,
                                  color: Color(0xFFFFC107),
                                );
                              }),
                              SizedBox(width: 4),
                              Text(
                                '(${event['reviewsCount'] ?? 0})',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white60
                                      : Color(0xFF999999),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Badge catégorie (positionné en haut à gauche)
            Positioned(
              top: 20,
              left: 20,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _getCategoryColor(event['category']),
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 6),
                    Text(
                      event['category'] ?? 'Événement',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF333333),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Bouton favori (en haut à droite)
            Positioned(
              top: 20,
              right: 20,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  Iconsax.heart_outline,
                  size: 16,
                  color: Color(0xFF333333),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

// Fonction helper pour formater la date de l'événement
  String _formatEventDate(dynamic date) {
    try {
      DateTime dateTime;

      // Si c'est une string au format "2/6/2025"
      if (date is String) {
        final parts = date.split('/');
        if (parts.length == 3) {
          dateTime = DateTime(
            int.parse(parts[2]), // année
            int.parse(parts[1]), // mois
            int.parse(parts[0]), // jour
          );
        } else {
          return date; // Retourner la date telle quelle si format non reconnu
        }
      } else if (date is Timestamp) {
        dateTime = date.toDate();
      } else if (date is DateTime) {
        dateTime = date;
      } else {
        return 'Date à venir';
      }

      final List<String> mois = [
        'Jan',
        'Fév',
        'Mar',
        'Avr',
        'Mai',
        'Juin',
        'Juil',
        'Août',
        'Sep',
        'Oct',
        'Nov',
        'Déc'
      ];

      final String jour = dateTime.day.toString().padLeft(2, '0');
      final String nomMois = mois[dateTime.month - 1];
      final String annee = dateTime.year.toString();

      return '$jour $nomMois $annee';
    } catch (e) {
      print('Erreur lors du formatage de la date: $e');
      return 'Date à venir';
    }
  }

  Color _getCategoryColor(String? category) {
    switch (category?.toLowerCase()) {
      case 'concert':
        return Color(0xFFE91E63);
      case 'festival':
        return Color(0xFF9C27B0);
      case 'chill':
        return Color(0xFF2196F3);
      case 'sport':
        return Color(0xFF4CAF50);
      case 'culture':
        return Color(0xFFFF9800);

      case 'restaurant':
        return Color(0xFFFF5E7A);
      case 'café':
        return Color(0xFF795548);
      case 'bar & lounge':
      case 'bar':
      case 'lounge':
        return Color(0xFF5B86E5);
      case 'plage':
        return Color(0xFF00C9FF);
      case 'musée':
        return Color(0xFFB721FF);
      case 'boutique':
        return Color(0xFFFF6B81);
      case 'parc':
        return Color(0xFF56AB2F);
      case 'hôtel':
        return Color(0xFFFF9945);
      case 'cinéma':
        return Color(0xFFE91E63);
      case 'spa':
        return Color(0xFF9C27B0);

      case 'exposition':
        return Color(0xFF21D4FD);
      case 'marché':
        return Color(0xFFFF5722);
      case 'atelier':
        return Color(0xFF8D6E63);
      case 'spectacle':
        return Color(0xFF7C4DFF);
      case 'soirée':
        return Color(0xFF9C27B0);
      case 'gastronomie':
        return Color(0xFFFF9800);

      default:
        return Color(0xFF607D8B);
    }
  }

  Widget _buildNearbySection(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('À proximité 📍', onSeeAll: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => GenericListScreen(
                  title: 'À proximité',
                  items: _nearbyPlaces,
                  type: 'place',
                  loadMoreFunction: () =>
                      _homeService.getAllNearbyPlaces(position: _userPosition),
                ),
              ),
            );
          }),
          SizedBox(height: 16),
          Container(
            height: 160,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16),
              itemCount: _nearbyPlaces.length,
              itemBuilder: (context, index) {
                return _buildNearbyCard(context, _nearbyPlaces[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyCard(BuildContext context, Map<String, dynamic> place) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PlaceDetailScreen(placeId: place['id']),
          ),
        );
      },
      child: Container(
        width: 280,
        margin: EdgeInsets.only(right: 16),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 100,
              height: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                image: DecorationImage(
                  image: NetworkImage(place['image']),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(0xFF6C4BFB).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      place['category'],
                      style: TextStyle(
                        color: Color(0xFF6C4BFB),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    place['name'],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: Color(0xFFF24570),
                      ),
                      SizedBox(width: 4),
                      Text(
                        place['distance'],
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : Color(0xFF757575),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: Colors.amber,
                      ),
                      SizedBox(width: 4),
                      Text(
                        place['rating'].toString(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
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
    );
  }

  Widget _buildFilteredSection(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header avec style plus moderne
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Découvrir 🔍',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Navigation vers voir tout
                  },
                  child: Text(
                    'Voir tout',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Color(0xFF666666),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          // Filtres redesignés
          Container(
            height: 36,
            margin: EdgeInsets.only(bottom: 24),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = _selectedFilter == filter;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedFilter = filter;
                    });
                    _loadFilteredPlaces();
                  },
                  child: Container(
                    margin: EdgeInsets.only(right: 8),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark ? Color(0xFF2A2A2A) : Color(0xFFF0F0F0))
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      border: isSelected
                          ? null
                          : Border.all(
                              color:
                                  isDark ? Colors.white12 : Color(0xFFE0E0E0),
                              width: 1,
                            ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: Color(0xFF4CAF50),
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 6),
                        ],
                        Text(
                          filter,
                          style: TextStyle(
                            fontSize: 14,
                            color: isSelected
                                ? (isDark ? Colors.white : Color(0xFF1A1A1A))
                                : (isDark ? Colors.white60 : Color(0xFF666666)),
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Liste moderne au lieu de grille
          if (_isLoadingPlaces)
            Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFF24570)),
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filteredPlaces.length,
              itemBuilder: (context, index) {
                return _buildHorizontalPlaceCard(
                    context, _filteredPlaces[index]);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildHorizontalPlaceCard(
      BuildContext context, Map<String, dynamic> place) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bool isFree = place['priceValue'] == 0 ||
        place['price'] == '0.0 FCFA' ||
        place['price'] == 'Gratuit';

    // Calcul de la distance si la localisation est disponible
    String? distance;
    if (_locationPermissionGranted &&
        _userPosition != null &&
        place['latitude'] != null &&
        place['longitude'] != null) {
      try {
        final double distanceInMeters = Geolocator.distanceBetween(
          _userPosition!.latitude,
          _userPosition!.longitude,
          place['latitude'].toDouble(),
          place['longitude'].toDouble(),
        );

        if (distanceInMeters < 1000) {
          distance = '${distanceInMeters.round()} m';
        } else {
          distance = '${(distanceInMeters / 1000).toStringAsFixed(1)} km';
        }
      } catch (e) {
        print('Erreur lors du calcul de la distance: $e');
      }
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PlaceDetailScreen(placeId: place['id']),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 16),
        height: 120,
        decoration: BoxDecoration(
          color: isDark ? Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withOpacity(0.3)
                  : Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Image à gauche
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
              child: Container(
                width: 110,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                  image: DecorationImage(
                    image: NetworkImage(place['image']),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            // Contenu à droite
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // En-tête avec catégorie et favori
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _getCategoryColor(place['category'])
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _getCategoryColor(place['category']),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    place['category'],
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          _getCategoryColor(place['category']),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Iconsax.heart_outline,
                          size: 20,
                          color: isDark ? Colors.white30 : Color(0xFF999999),
                        ),
                      ],
                    ),
                    // Nom du lieu
                    Text(
                      place['name'],
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Bottom row avec infos
                    Row(
                      children: [
                        // Rating
                        Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: Color(0xFFFFC107),
                        ),
                        SizedBox(width: 4),
                        Text(
                          place['rating'].toString(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Color(0xFF666666),
                          ),
                        ),
                        // Distance (affichée seulement si disponible)
                        if (distance != null) ...[
                          SizedBox(width: 12),
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withOpacity(0.08)
                                  : Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Iconsax.location_outline,
                                  size: 12,
                                  color: Color(0xFFF24570),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  distance,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark
                                        ? Colors.white70
                                        : Color(0xFF666666),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        // Spacer flexible pour pousser le prix à droite
                        Expanded(child: SizedBox()),
                        // Prix avec gestion de la couleur
                        Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isFree
                                ? Color(0xFF4CAF50).withOpacity(0.1)
                                : Color(0xFFF24570).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            place['price'],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isFree
                                  ? Color(0xFF4CAF50)
                                  : Color(0xFFF24570),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

// Optionnel : Si vous voulez que la distance soit mise à jour quand la position change,
// ajoutez cette méthode pour rafraîchir les lieux filtrés quand la position est mise à jour :

  Future<void> _refreshFilteredPlacesWithDistance() async {
    if (_filteredPlaces.isNotEmpty &&
        _userPosition != null &&
        _locationPermissionGranted) {
      setState(() {
        // Force un rebuild pour recalculer les distances
      });
    }
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: Text(
                'Voir tout',
                style: TextStyle(
                  // color: Color(0xFFF24570),
                  // color: Color(0xFF757575),
                  color: Color(0xFFF24570),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        _promotions.length,
        (index) => AnimatedContainer(
          duration: Duration(milliseconds: 300),
          margin: EdgeInsets.symmetric(horizontal: 4),
          // width: _currentPromoIndex == index ? 16 : 8,
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: _currentPromoIndex == index
                ? Color(0xFFF24570)
                : Colors.grey.withOpacity(0.3),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(bool isDark) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : Color(0xFFF5F5F5),
      ),
      child: Icon(
        Icons.person_rounded,
        color: isDark ? Colors.white : Color(0xFF757575),
        size: 24,
      ),
    );
  }

  Future<void> _loadUserInfo() async {
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;
    final FirebaseAuth _auth = FirebaseAuth.instance;

    try {
      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        final userDoc =
            await _firestore.collection('users').doc(currentUser.uid).get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          final pseudo = userData['pseudo'];
          final prenom = userData['prenom'];
          final photo = userData['photo'] ?? '';

          if (mounted) {
            setState(() {
              _userName = pseudo ?? prenom ?? 'Utilisateur';
              _userPhoto = photo;
            });
          }

          await _loadUserLocationWithCache();
        }
      }
    } catch (e) {
      print('Erreur lors du chargement des informations utilisateur: $e');
      if (mounted) {
        setState(() {
          _userName = 'Utilisateur';
          _userLocation = 'Prêt à explorer ?';
        });
      }
    }
  }

  Future<void> _loadUserLocationWithCache() async {
    if (!mounted) return;

    final cachedLocation = await LocationCacheService.getCachedLocation();

    if (cachedLocation != null) {
      if (mounted) {
        setState(() {
          _userLocation = cachedLocation['location'];
          _locationPermissionGranted = cachedLocation['permissionGranted'];
          _isLoadingLocation = false;
        });
      }

      _refreshLocationInBackground();
      return;
    }

    await _loadUserLocationFromDevice();
  }

  Future<void> _loadUserLocationFromDevice() async {
    if (!mounted) return;

    setState(() {
      _isLoadingLocation = true;
      _userLocation = 'Chargement...';
    });

    try {
      final position = await _homeService.getCurrentLocationR();

      if (position != null) {
        setState(() {
          _locationPermissionGranted = true;
          _userPosition = position;
        });

        final finalLocation = await _fetchAddressFromNominatim(
            position.latitude, position.longitude);

        await LocationCacheService.saveLocation(finalLocation, true);

        if (mounted) {
          setState(() {
            _userLocation = finalLocation;
            _isLoadingLocation = false;
          });
        }

        _loadNearbyPlacesWithPosition(position);
      } else {
        const fallbackText = 'Prêt à explorer ?';

        await LocationCacheService.saveLocation(fallbackText, false);

        if (mounted) {
          setState(() {
            _locationPermissionGranted = false;
            _userLocation = fallbackText;
            _isLoadingLocation = false;
            _userPosition = null;
          });
        }
      }
    } catch (e) {
      print('Erreur lors du chargement de la localisation: $e');
      const fallbackText = 'Prêt à explorer ?';

      await LocationCacheService.saveLocation(fallbackText, false);

      if (mounted) {
        setState(() {
          _locationPermissionGranted = false;
          _userLocation = fallbackText;
          _isLoadingLocation = false;
          _userPosition = null;
        });
      }
    }
  }

  Future<void> _refreshLocationInBackground() async {
    await Future.delayed(Duration(seconds: 2));

    try {
      final position = await _homeService.getCurrentLocationR();

      if (position != null) {
        final newLocation = await _fetchAddressFromNominatim(
            position.latitude, position.longitude);

        await LocationCacheService.saveLocation(newLocation, true);

        if (mounted && _userLocation != newLocation) {
          setState(() {
            _userLocation = newLocation;
            _locationPermissionGranted = true;
            _userPosition = position;
          });

          _loadNearbyPlacesWithPosition(position);
        }
      }
    } catch (e) {
      print('Erreur lors de l\'actualisation en arrière-plan: $e');
    }
  }

  Future<String> _fetchAddressFromNominatim(double lat, double lon) async {
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lon',
    );

    try {
      final response = await http.get(url, headers: {
        'User-Agent': 'DjayeApp (contact@djaye.app)',
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['address'] ?? {};

        final quartier = address['neighbourhood'] ??
            address['suburb'] ??
            address['residential'] ??
            address['hamlet'] ??
            address['village'];
        final ville = address['city'] ??
            address['town'] ??
            address['municipality'] ??
            address['county'] ??
            address['state'];

        if (quartier != null && ville != null) {
          return "$quartier, $ville";
        } else if (ville != null) {
          return ville;
        } else {
          return "Cotonou, Bénin";
        }
      } else {
        print("Erreur HTTP Nominatim ${response.statusCode}");
        return "Cotonou, Bénin";
      }
    } catch (e) {
      print("Erreur Nominatim: $e");
      return "Cotonou, Bénin";
    }
  }

  Future<void> _loadPromotions() async {
    if (!mounted) return;

    setState(() {
      _isLoadingPromotions = true;
    });

    try {
      final promotions = await _homeService.getPromotions();
      if (mounted) {
        setState(() {
          _promotions = promotions;
          _isLoadingPromotions = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des promotions: $e');
      if (mounted) {
        setState(() {
          _isLoadingPromotions = false;
        });
      }
    }
  }

  Future<void> _loadEvents() async {
    if (!mounted) return;

    setState(() {
      _isLoadingEvents = true;
    });

    try {
      final events = await _homeService.getEvents();
      if (mounted) {
        setState(() {
          _events = events;
          _isLoadingEvents = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des événements: $e');
      if (mounted) {
        setState(() {
          _isLoadingEvents = false;
        });
      }
    }
  }

  Future<void> _loadNearbyPlaces() async {
    if (!mounted) return;

    if (_userPosition != null) {
      await _loadNearbyPlacesWithPosition(_userPosition!);
      return;
    }

    setState(() {
      _isLoadingNearby = true;
    });

    try {
      final places = await _homeService.getNearbyPlaces();
      if (mounted) {
        setState(() {
          _nearbyPlaces = places;
          _isLoadingNearby = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des lieux à proximité: $e');
      if (mounted) {
        setState(() {
          _isLoadingNearby = false;
        });
      }
    }
  }

  Future<void> _loadNearbyPlacesWithPosition(Position position) async {
    if (!mounted) return;

    setState(() {
      _isLoadingNearby = true;
    });

    try {
      final places = await _homeService.getNearbyPlaces(position: position);
      if (mounted) {
        setState(() {
          _nearbyPlaces = places;
          _isLoadingNearby = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des lieux à proximité: $e');
      if (mounted) {
        setState(() {
          _isLoadingNearby = false;
        });
      }
    }
  }

  void _autoScrollPromo() {
    if (!mounted || _promotions.isEmpty) return;

    _currentPromoIndex = (_currentPromoIndex + 1) % _promotions.length;
    if (_promoController.hasClients) {
      _promoController.animateToPage(
        _currentPromoIndex,
        duration: Duration(milliseconds: 800),
        curve: Curves.easeInOut,
      );
    }

    Future.delayed(Duration(seconds: 5), () {
      _autoScrollPromo();
    });
  }
}

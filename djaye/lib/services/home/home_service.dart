import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  /// Récupère les promotions actives
  Future<List<Map<String, dynamic>>> getPromotions({int limit = 5}) async {
    try {
      final now = Timestamp.now();
      final QuerySnapshot promoSnapshot = await _firestore
          .collection('promotions')
          .where('validDe', isLessThanOrEqualTo: now)
          .where('validJusquAu', isGreaterThanOrEqualTo: now)
          .limit(limit)
          .get();

      final List<Map<String, dynamic>> promotions = [];
      
      for (var doc in promoSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        if (data['typeCible'] == 'lieu' && data['cible_id'] != null) {
          final String cibleId = data['cible_id'];
          
          try {
            final placeDoc = await _firestore
                .collection('lieux')
                .doc(cibleId)
                .get();
                
            if (placeDoc.exists) {
              final placeData = placeDoc.data() as Map<String, dynamic>;
              
              Color promoColor;
              if (placeData['categorieId'] != null) {
                final categoryDoc = await _firestore
                    .collection('categories')
                    .doc(placeData['categorieId'])
                    .get();
                    
                if (categoryDoc.exists && categoryDoc.data()?['couleur'] != null) {
                  promoColor = Color(int.parse(categoryDoc.data()?['couleur'].replaceAll('#', '0xFF')));
                } else {
                  final colors = [
                    Color(0xFFE94D97),
                    Color(0xFF6C4BFB),
                    Color(0xFFFF6B81),
                    Color(0xFF43A047),
                    Color(0xFF3949AB),
                  ];
                  promoColor = colors[promotions.length % colors.length];
                }
              } else {
                promoColor = Color(0xFF6C4BFB); 
              }
              
              promotions.add({
                'id': doc.id,
                'placeId': cibleId,
                'title': data['titre'] ?? 'Promotion spéciale',
                'description': data['description'] ?? '',
                'remiseType': data['remiseType'] ?? 'percentage',
                'remiseValue': data['valeurRemise'] ?? '0',
                'image': placeData['photoCouverture'] ?? '',
                'placeName': placeData['nom'] ?? 'Lieu partenaire',
                'placeCategory': placeData['categorieNom'] ?? 'Lieu',
                'color': promoColor,
                'validUntil': data['validJusquAu'],
              });
            }
          } catch (e) {
            print('Erreur lors du chargement du lieu pour la promotion: $e');
          }
        }
      }

      return promotions;
    } catch (e) {
      print('Erreur lors du chargement des promotions: $e');
      return [];
    }
  }
  
  /// Récupère les lieux à proximité de l'utilisateur
  Future<List<Map<String, dynamic>>> getNearbyPlaces({int limit = 5}) async {
    try {
      // TODO: Implémenter la logique de proximité avec MapBox API
      // Pour l'instant, on utilise des lieux aléatoires
      final QuerySnapshot snapshot = await _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .limit(limit)
          .get();

      final List<Map<String, dynamic>> places = [];
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        places.add(_formatPlaceData(doc.id, data));
      }
      
      // On mélange pour simuler la proximité aléatoire
      places.shuffle();
      return places;
    } catch (e) {
      print('Erreur lors du chargement des lieux à proximité: $e');
      return [];
    }
  }
  
  /// Récupère les nouveaux lieux
  Future<List<Map<String, dynamic>>> getNewPlaces({int limit = 5}) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      final List<Map<String, dynamic>> places = [];
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        places.add(_formatPlaceData(doc.id, data));
      }
      
      return places;
    } catch (e) {
      print('Erreur lors du chargement des nouveaux lieux: $e');
      return [];
    }
  }
  
  /// Récupère les lieux tendances (bien notés)
  Future<List<Map<String, dynamic>>> getTrendingPlaces({int limit = 5}) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .orderBy('rating', descending: true)
          .limit(limit)
          .get();

      final List<Map<String, dynamic>> places = [];
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        places.add(_formatPlaceData(doc.id, data));
      }
      
      return places;
    } catch (e) {
      print('Erreur lors du chargement des lieux tendance: $e');
      return [];
    }
  }
  
  /// Récupère les lieux recommandés pour l'utilisateur
  Future<List<Map<String, dynamic>>> getRecommendedPlaces({int limit = 5}) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        return [];
      }
      
      // Récupérer les catégories favorites de l'utilisateur
      final userDoc = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .get();
      
      List<String> followedPlaces = [];
      List<String> favoriteCategories = [];
      
      if (userDoc.exists) {
        final userData = userDoc.data();
        followedPlaces = List<String>.from(userData?['followedPlaces'] ?? []);
        favoriteCategories = List<String>.from(userData?['favoriteCategories'] ?? []);
      }
      
      // Si l'utilisateur a des catégories favorites, on priorise les lieux de ces catégories
      if (favoriteCategories.isNotEmpty) {
        final QuerySnapshot snapshot = await _firestore
            .collection('lieux')
            .where('visibilite', isEqualTo: true)
            .where('categorieId', whereIn: favoriteCategories.take(10).toList())
            .limit(limit)
            .get();

        final List<Map<String, dynamic>> places = [];
        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          places.add(_formatPlaceData(doc.id, data));
        }
        
        if (places.length >= limit) {
          return places;
        }
        
        // Si on n'a pas assez de lieux, on complète avec d'autres
        final int remainingPlaces = limit - places.length;
        
        final QuerySnapshot otherSnapshot = await _firestore
            .collection('lieux')
            .where('visibilite', isEqualTo: true)
            .orderBy('rating', descending: true)
            .limit(remainingPlaces)
            .get();
            
        for (var doc in otherSnapshot.docs) {
          // On évite les doublons
          if (!places.any((p) => p['id'] == doc.id)) {
            final data = doc.data() as Map<String, dynamic>;
            places.add(_formatPlaceData(doc.id, data));
          }
        }
        
        return places;
      } else {
        // Utiliser les lieux tendance comme recommandations par défaut
        return getTrendingPlaces(limit: limit);
      }
    } catch (e) {
      print('Erreur lors du chargement des lieux recommandés: $e');
      return [];
    }
  }
  
  /// Récupère les événements à venir
  Future<List<Map<String, dynamic>>> getUpcomingEvents({int limit = 5}) async {
    try {
      final now = Timestamp.now();
      final QuerySnapshot snapshot = await _firestore
          .collection('evenements')
          .where('visibilite', isEqualTo: true)
          .where('dateFin', isGreaterThan: now)
          .orderBy('dateFin')
          .limit(limit)
          .get();

      final List<Map<String, dynamic>> events = [];
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        String formattedDate = 'Date à venir';
        if (data['dateDebut'] != null) {
          final dateDebut = (data['dateDebut'] as Timestamp).toDate();
          formattedDate = '${dateDebut.day}/${dateDebut.month}/${dateDebut.year}';
        }

        events.add({
          'id': doc.id,
          'name': data['nom'] ?? 'Sans nom',
          'category': data['categorieNom'] ?? 'Événement',
          'price': data['prixEntree'] != null
              ? '${data['prixEntree']} FCFA'
              : 'Gratuit',
          'priceValue': data['prixEntree'] ?? 0,
          'date': formattedDate,
          'image': data['photoCouverture'] ?? '',
          'description': data['description'] ?? '',
          'location': data['lieuNom'] ?? '',
          'address': data['adresse'] ?? '',
        });
      }
      
      return events;
    } catch (e) {
      print('Erreur lors du chargement des événements: $e');
      return [];
    }
  }
  
  /// Récupère les catégories de lieux
  Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('categories')
          .where('type', isEqualTo: 'place')
          .get();

      final List<Map<String, dynamic>> categories = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final id = doc.id;

        String emoji = _getEmojiForCategory(data['nom']?.toLowerCase() ?? '');

        Color color1 = data['couleur'] != null
            ? Color(int.parse(data['couleur'].replaceAll('#', '0xFF')))
            : Color(0xFFFF5E7A);
        Color color2 = color1.withOpacity(0.7);

        return {
          'id': id,
          'name': data['nom'] ?? 'Catégorie',
          'emoji': emoji,
          'colors': [color1, color2],
        };
      }).toList();
      
      return categories;
    } catch (e) {
      print('Erreur lors du chargement des catégories: $e');
      return _getDefaultCategories();
    }
  }
  
  /// Récupère le nom d'utilisateur
  Future<String> getUserName() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        return 'Utilisateur';
      }
      
      final userDoc = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        final pseudo = userData['pseudo'];
        final prenom = userData['prenom'];

        return pseudo ?? prenom ?? 'Utilisateur';
      }
      
      return 'Utilisateur';
    } catch (e) {
      print('Erreur lors du chargement du nom d\'utilisateur: $e');
      return 'Utilisateur';
    }
  }
  
  /// Formatte les données d'un lieu
  Map<String, dynamic> _formatPlaceData(String id, Map<String, dynamic> data) {
    return {
      'id': id,
      'name': data['nom'] ?? 'Sans nom',
      'category': data['categorieNom'] ?? 'Lieu',
      'rating': (data['rating'] ?? 0).toDouble(),
      'price': data['prixEntree'] != null
          ? '${data['prixEntree']} FCFA'
          : 'Gratuit',
      'priceValue': data['prixEntree'] ?? 0,
      'distance': '-- km', 
      'image': data['photoCouverture'] ?? '',
      'address': data['adresse'] ?? '',
      'description': data['description'] ?? '',
      'latitude': data['latitude'] ?? 0.0,
      'longitude': data['longitude'] ?? 0.0,
      'createdAt': data['createdAt'],
    };
  }
  
  /// Emoji par défaut pour chaque catégorie
  String _getEmojiForCategory(String categoryName) {
    final name = categoryName.toLowerCase();

    if (name.contains('restaurant') || name.contains('resto')) {
      return '🍽️';
    } else if (name.contains('café') || name.contains('cafe') || name.contains('coffee')) {
      return '☕';
    } else if (name.contains('bar') || name.contains('lounge') || name.contains('pub')) {
      return '🍻';
    } else if (name.contains('plage') || name.contains('beach')) {
      return '🏖️';
    } else if (name.contains('musée') || name.contains('musee') || name.contains('museum')) {
      return '🏛️';
    } else if (name.contains('boutique') || name.contains('shop') || name.contains('shopping')) {
      return '🛍️';
    } else if (name.contains('parc') || name.contains('park') || name.contains('jardin')) {
      return '🌳';
    } else if (name.contains('hôtel') || name.contains('hotel')) {
      return '🏨';
    } else if (name.contains('cinéma') || name.contains('cinema') || name.contains('movie')) {
      return '🎬';
    } else if (name.contains('concert') || name.contains('music')) {
      return '🎵';
    } else if (name.contains('exposition') || name.contains('exhibition') || name.contains('art')) {
      return '🎨';
    } else if (name.contains('festival') || name.contains('fête') || name.contains('fete')) {
      return '🎪';
    } else if (name.contains('sport') || name.contains('match')) {
      return '⚽';
    } else if (name.contains('spectacle') || name.contains('théâtre') || name.contains('theatre')) {
      return '🎭';
    }
    
    return '📍';
  }
  
  /// Catégories par défaut
  List<Map<String, dynamic>> _getDefaultCategories() {
    return [
      {
        'name': 'Restaurants',
        'emoji': '🍽️',
        'colors': [Color(0xFFFF5E7A), Color(0xFFFF9945)],
      },
      {
        'name': 'Bars',
        'emoji': '🍻',
        'colors': [Color(0xFF36D1DC), Color(0xFF5B86E5)],
      },
      {
        'name': 'Plages',
        'emoji': '🏖️',
        'colors': [Color(0xFF00C9FF), Color(0xFF92FE9D)],
      },
      {
        'name': 'Musées',
        'emoji': '🏛️',
        'colors': [Color(0xFFB721FF), Color(0xFF21D4FD)],
      },
      {
        'name': 'Parcs',
        'emoji': '🌳',
        'colors': [Color(0xFF56AB2F), Color(0xFFA8E063)],
      },
      {
        'name': 'Hôtels',
        'emoji': '🏨',
        'colors': [Color(0xFFFF8008), Color(0xFFFFC837)],
      },
      {
        'name': 'Sports',
        'emoji': '⚽',
        'colors': [Color(0xFFBC4E9C), Color(0xFFF80759)],
      },
      {
        'name': 'Shopping',
        'emoji': '🛍️',
        'colors': [Color(0xFF396AFC), Color(0xFF2948FF)],
      },
    ];
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'dart:math';

class HomeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final int _limitPerSection = 5;
  final int _limitForFullList = 20;

  // Récupération du nom d'utilisateur
  Future<String> getUserName() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          final pseudo = userData['pseudo'];
          final prenom = userData['prenom'];

          return pseudo ?? prenom ?? 'Utilisateur';
        }
      }
      return 'Utilisateur';
    } catch (e) {
      print('Erreur lors du chargement des informations utilisateur: $e');
      return 'Utilisateur';
    }
  }

  // Récupération des catégories de lieux
  Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final snapshot = await _firestore
          .collection('categories')
          .where('type', isEqualTo: 'place')
          .orderBy('order')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        final id = doc.id;

        String emoji = _getEmojiForCategory(data['nom']?.toLowerCase() ?? '');

        final color1 = data['couleur'] != null
            ? Color(int.parse(data['couleur'].replaceAll('#', '0xFF')))
            : Color(0xFFFF5E7A);
        final color2 = color1.withOpacity(0.7);

        return {
          'id': id,
          'name': data['nom'] ?? 'Catégorie',
          'emoji': emoji,
          'colors': [color1, color2],
        };
      }).toList();
    } catch (e) {
      print('Erreur lors du chargement des catégories: $e');
      return [];
    }
  }

  // Chargement des événements
  Future<List<Map<String, dynamic>>> getEvents() async {
    try {
      final now = Timestamp.now();
      final snapshot = await _firestore
          .collection('evenements')
          .where('visibilite', isEqualTo: true)
          .where('dateFin', isGreaterThan: now)
          .orderBy('dateFin')
          .limit(_limitPerSection)
          .get();

      return _processEventDocs(snapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement des événements: $e');
      return [];
    }
  }
  
  Future<List<Map<String, dynamic>>> getAllEvents({int pageSize = 20, DocumentSnapshot? lastDoc}) async {
    try {
      final now = Timestamp.now();
      Query query = _firestore
          .collection('evenements')
          .where('visibilite', isEqualTo: true)
          .where('dateFin', isGreaterThan: now)
          .orderBy('dateFin');
      
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }
      
      final snapshot = await query.limit(pageSize).get();
      
      return _processEventDocs(snapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement de tous les événements: $e');
      return [];
    }
  }

  // Récupération des promotions actives pour la page d'accueil
  Future<List<Map<String, dynamic>>> getPromotions() async {
    try {
      final now = Timestamp.now();
      final promoSnapshot = await _firestore
          .collection('promotions')
          .where('validDe', isLessThanOrEqualTo: now)
          .where('validJusquAu', isGreaterThanOrEqualTo: now)
          .limit(_limitPerSection)
          .get();

      return await _processPromotions(promoSnapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement des promotions: $e');
      return [];
    }
  }
  
  Future<List<Map<String, dynamic>>> getAllPromotions({int pageSize = 20, DocumentSnapshot? lastDoc}) async {
    try {
      final now = Timestamp.now();
      Query query = _firestore
          .collection('promotions')
          .where('validDe', isLessThanOrEqualTo: now)
          .where('validJusquAu', isGreaterThanOrEqualTo: now);
      
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }
      
      final promoSnapshot = await query.limit(pageSize).get();

      return await _processPromotions(promoSnapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement de toutes les promotions: $e');
      return [];
    }
  }

  // Récupération des lieux à proximité pour la page d'accueil
  Future<List<Map<String, dynamic>>> getNearbyPlaces() async {
    try {
      // Obtenir la position actuelle
      final position = await getCurrentLocationR();
      if (position == null) {
        return [];
      }

      // Définir la distance maximale (en kilomètres)
      final double maxDistance = 10.0; // 10 km

      final snapshot = await _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .limit(50) 
          .get();

      // Filtrer les lieux par distance
      List<Map<String, dynamic>> nearbyPlaces = await _filterPlacesByDistance(snapshot.docs, position, maxDistance);
      
      // Trier par distance et limiter
      nearbyPlaces.sort((a, b) {
        final distanceA = double.tryParse(a['distance'].split(' ')[0]) ?? 0;
        final distanceB = double.tryParse(b['distance'].split(' ')[0]) ?? 0;
        return distanceA.compareTo(distanceB);
      });
      
      // Limiter au nombre souhaité pour la page d'accueil
      if (nearbyPlaces.length > _limitPerSection) {
        nearbyPlaces = nearbyPlaces.sublist(0, _limitPerSection);
      }

      return nearbyPlaces;
    } catch (e) {
      print('Erreur lors du chargement des lieux à proximité: $e');
      return [];
    }
  }
  
  Future<List<Map<String, dynamic>>> getAllNearbyPlaces({int pageSize = 50}) async {
    try {
      final position = await getCurrentLocationR();
      if (position == null) {
        return [];
      }

      final double maxDistance = 10.0; // 10 km

      final snapshot = await _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .limit(100) 
          .get();

      List<Map<String, dynamic>> nearbyPlaces = await _filterPlacesByDistance(snapshot.docs, position, maxDistance);
      
      // Trier par distance
      nearbyPlaces.sort((a, b) {
        final distanceA = double.tryParse(a['distance'].split(' ')[0]) ?? 0;
        final distanceB = double.tryParse(b['distance'].split(' ')[0]) ?? 0;
        return distanceA.compareTo(distanceB);
      });

      return nearbyPlaces;
    } catch (e) {
      print('Erreur lors du chargement de tous les lieux à proximité: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getNewPlaces() async {
    try {
      final snapshot = await _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(_limitPerSection)
          .get();

      return _processPlaceDocs(snapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement des nouveaux lieux: $e');
      return [];
    }
  }
  
  Future<List<Map<String, dynamic>>> getAllNewPlaces({int pageSize = 20, DocumentSnapshot? lastDoc}) async {
    try {
      Query query = _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .orderBy('createdAt', descending: true);
      
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }
      
      final snapshot = await query.limit(pageSize).get();

      return _processPlaceDocs(snapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement de tous les nouveaux lieux: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getTrendingPlaces() async {
    try {
      final snapshot = await _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .orderBy('rating', descending: true)
          .limit(_limitPerSection)
          .get();

      return _processPlaceDocs(snapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement des lieux tendances: $e');
      return [];
    }
  }
  
  Future<List<Map<String, dynamic>>> getAllTrendingPlaces({int pageSize = 20, DocumentSnapshot? lastDoc}) async {
    try {
      Query query = _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .orderBy('rating', descending: true);
      
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }
      
      final snapshot = await query.limit(pageSize).get();

      return _processPlaceDocs(snapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement de tous les lieux tendances: $e');
      return [];
    }
  }

  // Récupération des lieux recommandés basés sur les favoris de l'utilisateur
  Future<List<Map<String, dynamic>>> getRecommendedPlaces() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        return [];
      }

      // Récupération des favoris/suivis de l'utilisateur
      List<String> favoritePlaceIds = [];
      List<String> favoriteCategories = [];

      // Récupération des lieux suivis par l'utilisateur
      final lieuQuery = await _firestore
          .collection('lieux')
          .where('followers', arrayContains: currentUser.uid)
          .limit(10)
          .get();

      for (var doc in lieuQuery.docs) {
        favoritePlaceIds.add(doc.id);
        if (doc.data()['categorieId'] != null) {
          favoriteCategories.add(doc.data()['categorieId']);
        }
      }

      // Si aucun favori, les lieux tendances
      if (favoriteCategories.isEmpty) {
        return await getTrendingPlaces();
      }

      // Récupération des lieux similaires basés sur les catégories préférées
      final snapshot = await _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .where('categorieId', whereIn: favoriteCategories.length > 10 
              ? favoriteCategories.sublist(0, 10) 
              : favoriteCategories)
          .limit(_limitPerSection)
          .get();

      List<Map<String, dynamic>> recommendedPlaces = snapshot.docs
          .where((doc) => !favoritePlaceIds.contains(doc.id)) // Exclure les lieux déjà favoris
          .map((doc) => _processPlaceDoc(doc))
          .toList();

      // Si aucune recommandation, on retourne les lieux les mieux notés
      if (recommendedPlaces.isEmpty) {
        return await getTrendingPlaces();
      }

      return recommendedPlaces;
    } catch (e) {
      print('Erreur lors du chargement des lieux recommandés: $e');
      return [];
    }
  }
  
  Future<List<Map<String, dynamic>>> getAllRecommendedPlaces({int pageSize = 20, DocumentSnapshot? lastDoc}) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        return await getAllTrendingPlaces(pageSize: pageSize, lastDoc: lastDoc);
      }

      // Récupération des favoris/suivis de l'utilisateur
      List<String> favoritePlaceIds = [];
      List<String> favoriteCategories = [];

      // Récupération des lieux suivis par l'utilisateur
      final lieuQuery = await _firestore
          .collection('lieux')
          .where('followers', arrayContains: currentUser.uid)
          .get();

      for (var doc in lieuQuery.docs) {
        favoritePlaceIds.add(doc.id);
        if (doc.data()['categorieId'] != null) {
          favoriteCategories.add(doc.data()['categorieId']);
        }
      }

      // Si aucun favori, retourner les lieux tendances
      if (favoriteCategories.isEmpty) {
        return await getAllTrendingPlaces(pageSize: pageSize, lastDoc: lastDoc);
      }

      // Récupération des lieux similaires basés sur les catégories préférées
      Query query = _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .where('categorieId', whereIn: favoriteCategories.length > 10 
              ? favoriteCategories.sublist(0, 10)
              : favoriteCategories);
      
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }
      
      final snapshot = await query.limit(pageSize).get();

      List<Map<String, dynamic>> recommendedPlaces = snapshot.docs
          .where((doc) => !favoritePlaceIds.contains(doc.id))
          .map((doc) => _processPlaceDoc(doc))
          .toList();

      // Si aucune recommandation, retourner les lieux les mieux notés
      if (recommendedPlaces.isEmpty) {
        return await getAllTrendingPlaces(pageSize: pageSize, lastDoc: lastDoc);
      }

      return recommendedPlaces;
    } catch (e) {
      print('Erreur lors du chargement de tous les lieux recommandés: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getFilteredPlaces(String? categoryName, {int pageSize = 20, DocumentSnapshot? lastDoc}) async {
    try {
      Query query = _firestore
          .collection('lieux')
          .where('visibilite', isEqualTo: true);
          
      if (categoryName != null) {
        query = query.where('categorieNom', isEqualTo: categoryName);
      }
      
      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }
      
      final snapshot = await query.limit(pageSize).get();

      return _processPlaceDocs(snapshot.docs);
    } catch (e) {
      print('Erreur lors du chargement des lieux filtrés: $e');
      return [];
    }
  }


  // Traitement des documents de lieux
  List<Map<String, dynamic>> _processPlaceDocs(List<DocumentSnapshot> docs) {
    return docs.map((doc) => _processPlaceDoc(doc)).toList();
  }
  
  // Traitement du document de lieu
  Map<String, dynamic> _processPlaceDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final GeoPoint? position = data['position'];
    
    return {
      'id': doc.id,
      'name': data['nom'] ?? 'Sans nom',
      'category': data['categorieNom'] ?? 'Lieu',
      'rating': (data['rating'] ?? 0.0).toDouble(),
      'price': data['prixEntree'] != null ? '${data['prixEntree']} FCFA' : 'Gratuit',
      'priceValue': data['prixEntree'] ?? 0.0,
      'distance': '-- km',
      'image': data['photoCouverture'] ?? '',
      'address': data['adresse'] ?? '',
      'description': data['description'] ?? '',
      'latitude': position?.latitude ?? 0.0,
      'longitude': position?.longitude ?? 0.0,
    };
  }
  
  // Traitement des documents d'événements
  List<Map<String, dynamic>> _processEventDocs(List<DocumentSnapshot> docs) {
    return docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;

      String formattedDate = 'Date à venir';
      if (data['dateDebut'] != null) {
        final dateDebut = (data['dateDebut'] as Timestamp).toDate();
        formattedDate = '${dateDebut.day}/${dateDebut.month}/${dateDebut.year}';
      }

      return {
        'id': doc.id,
        'name': data['nom'] ?? 'Sans nom',
        'category': data['categorieNom'] ?? 'Événement',
        'price': data['prixEntree'] != null ? '${data['prixEntree']} FCFA' : 'Gratuit',
        'priceValue': data['prixEntree'] ?? 0,
        'date': formattedDate,
        'dateDebut': data['dateDebut'],
        'dateFin': data['dateFin'],
        'image': data['photoCouverture'] ?? '',
        'description': data['description'] ?? '',
        'location': data['lieuNom'] ?? '',
        'address': data['adresse'] ?? '',
      };
    }).toList();
  }
  
  // Traitement des promotions
  Future<List<Map<String, dynamic>>> _processPromotions(List<DocumentSnapshot> promosDocs) async {
    final List<Map<String, dynamic>> promotions = [];

    for (var doc in promosDocs) {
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
            
            // Déterminer la couleur
            int promoColor;
            if (placeData['categorieId'] != null) {
              final categoryDoc = await _firestore
                  .collection('categories')
                  .doc(placeData['categorieId'])
                  .get();
                  
              if (categoryDoc.exists && categoryDoc.data()?['couleur'] != null) {
                promoColor = int.parse(categoryDoc.data()?['couleur'].replaceAll('#', '0xFF'));
              } else {
                // Couleurs par défaut
                final colors = [
                  0xFFE94D97,
                  0xFF6C4BFB,
                  0xFFFF6B81,
                  0xFF43A047,
                  0xFF3949AB,
                ];
                promoColor = colors[promotions.length % colors.length];
              }
            } else {
              promoColor = 0xFF6C4BFB; // Couleur par défaut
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
              'color': Color(promoColor),
              'validUntil': data['validJusquAu'],
            });
          }
        } catch (e) {
          print('Erreur lors du chargement du lieu pour la promotion: $e');
        }
      }
    }

    return promotions;
  }
  
  // Filtrer les lieux par distance
  Future<List<Map<String, dynamic>>> _filterPlacesByDistance(
    List<DocumentSnapshot> docs, 
    Position position, 
    double maxDistance
  ) async {
    List<Map<String, dynamic>> nearbyPlaces = [];
    
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      
        // Récupération de la position depuis le champ position (GeoPoint)
      final GeoPoint? positionGeoPoint = data['position'];
      
      // Si la position est nulle, passer au lieu suivant
      if (positionGeoPoint == null) continue;
      
      final double lat = positionGeoPoint.latitude;
      final double lng = positionGeoPoint.longitude;
      
      // Calculer la distance
      final distance = _calculateDistance(
        position.latitude, position.longitude,
        lat, lng
      );
      
      // Si dans le rayon souhaité, ajouter à la liste
      if (distance <= maxDistance) {
        nearbyPlaces.add({
          'id': doc.id,
          'name': data['nom'] ?? 'Sans nom',
          'category': data['categorieNom'] ?? 'Lieu',
          'rating': (data['rating'] ?? 0.0).toDouble(),
          'price': data['prixEntree'] != null ? '${data['prixEntree']} FCFA' : 'Gratuit',
          'priceValue': data['prixEntree'] ?? 0,
          'distance': '${distance.toStringAsFixed(1)} km',
          'image': data['photoCouverture'] ?? '',
          'address': data['adresse'] ?? '',
          'description': data['description'] ?? '',
          'latitude': lat,
          'longitude': lng,
        });
      }
    }
    
    return nearbyPlaces;
  }

  // Obtenir la position actuelle
  Future<Position?> getCurrentLocationR() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition();
    } catch (e) {
      print('Erreur lors de la récupération de la position: $e');
      return null;
    }
  }

  // Calculer la distance entre deux points
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // Rayon de la terre en km
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);

    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final double distance = earthRadius * c;

    return distance;
  }

  // Convertir les degrés en radians
  double _toRadians(double degree) {
    return degree * pi / 180;
  }

  // Obtenir un emoji pour une catégorie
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

  Future<Map<String, dynamic>> getDebugUserLocation() async {
    try {
      final position = await getCurrentLocationR();
      if (position == null) {
        return {
          'success': false,
          'message': 'Impossible d\'obtenir la position',
          'data': null
        };
      }

      return {
        'success': true,
        'message': 'Position obtenue avec succès',
        'data': {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
          'altitude': position.altitude,
          'speed': position.speed,
          'timestamp': position.timestamp.toIso8601String(),
        }
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
        'data': null
      };
    }
  }

Future<List<Map<String, dynamic>>> getPlacesByCategory(String categoryId, {int limit = 10}) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('lieux')
          .where('categoryId', isEqualTo: categoryId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des lieux par catégorie: $e');
      return [];
    }
  }

  // Charger plus de lieux pour une catégorie (pagination)
  Future<List<Map<String, dynamic>>> getMorePlacesByCategory(
    String categoryId, {
    String? lastDocId,
    int limit = 10,
  }) async {
    try {
      Query query = _firestore
          .collection('lieux')
          .where('categoryId', isEqualTo: categoryId)
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (lastDocId != null) {
        // Obtenir le document de référence pour le startAfter
        DocumentSnapshot lastDocSnapshot = await _firestore.collection('lieux').doc(lastDocId).get();
        query = query.startAfterDocument(lastDocSnapshot);
      }

      final QuerySnapshot snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      print('Erreur lors du chargement de plus de lieux par catégorie: $e');
      return [];
    }
  }

  // Récupérer les événements par catégorie
  Future<List<Map<String, dynamic>>> getEventsByCategory(String categoryId, {int limit = 10}) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('evenements')
          .where('categorieId', isEqualTo: categoryId)
          .orderBy('dateDebut', descending: false)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des événements par catégorie: $e');
      return [];
    }
  }

  // Charger plus d'événements pour une catégorie (pagination)
  Future<List<Map<String, dynamic>>> getMoreEventsByCategory(
    String categoryId, {
    String? lastDocId,
    int limit = 10,
  }) async {
    try {
      Query query = _firestore
          .collection('evenements')
          .where('categorieId', isEqualTo: categoryId)
          .orderBy('dateDebut', descending: false)
          .limit(limit);

      if (lastDocId != null) {
        // Obtenir le document de référence pour le startAfter
        DocumentSnapshot lastDocSnapshot = await _firestore.collection('evenements').doc(lastDocId).get();
        query = query.startAfterDocument(lastDocSnapshot);
      }

      final QuerySnapshot snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      print('Erreur lors du chargement de plus d\'événements par catégorie: $e');
      return [];
    }
  }

}
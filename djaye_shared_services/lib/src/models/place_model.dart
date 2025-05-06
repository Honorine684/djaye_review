import 'package:cloud_firestore/cloud_firestore.dart';

class Place {
  final String id;
  final String name;
  final String category;
  final double rating;
  final double price;
  final String priceFormatted;
  final String distance;
  final String image;
  final String address;
  final String description;
  final double latitude;
  final double longitude;
  final int views;
  final List<String> viewers;
  final List<String> followers;
  final bool isFavorite;
  
  Place({
    required this.id,
    required this.name,
    required this.category,
    this.rating = 0.0,
    this.price = 0.0,
    this.priceFormatted = 'Gratuit',
    this.distance = '',
    this.image = '',
    this.address = '',
    this.description = '',
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.views = 0,
    this.viewers = const [],
    this.followers = const [],
    this.isFavorite = false,
  });
  
  factory Place.fromMap(Map<String, dynamic> map, String id, {bool isFavorite = false}) {
    // Extraction des viewers et followers avec gestion des valeurs nulles
    List<String> viewersList = [];
    if (map['viewers'] != null) {
      viewersList = List<String>.from(map['viewers']);
    }
    
    List<String> followersList = [];
    if (map['followers'] != null) {
      followersList = List<String>.from(map['followers']);
    }

    final GeoPoint? position = map['position'];
    final double latitude = position?.latitude ?? 0.0;
    final double longitude = position?.longitude ?? 0.0;
    
    return Place(
      id: id,
      name: map['nom'] ?? 'Sans nom',
      category: map['categorieNom'] ?? 'Lieu',
      rating: (map['rating'] ?? 0.0).toDouble(),
      price: (map['prixEntree'] ?? 0.0).toDouble(),
      priceFormatted: map['prixEntree'] != null ? '${map['prixEntree']} FCFA' : 'Gratuit',
      distance: map['distance'] ?? '-- km',
      image: map['photoCouverture'] ?? '',
      address: map['adresse'] ?? '',
      description: map['description'] ?? '',
      latitude: latitude,       // Utilisez les valeurs extraites
      longitude: longitude, 
      views: map['views'] ?? 0,
      viewers: viewersList,
      followers: followersList,
      isFavorite: isFavorite,
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'nom': name,
      'categorieNom': category,
      'rating': rating,
      'prixEntree': price,
      'distance': distance,
      'photoCouverture': image,
      'adresse': address,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'views': views,
      'viewers': viewers,
      'followers': followers,
    };
  }
}
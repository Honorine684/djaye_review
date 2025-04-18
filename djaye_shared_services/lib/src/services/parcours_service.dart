import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_shared_services/src/models/parcours_model.dart';
import 'package:flutter/material.dart';

class ParcoursService {
  final CollectionReference parcoursCollection = 
      FirebaseFirestore.instance.collection('parcours');
  
  // Récupérer un parcours par son ID
  Future<Parcours?> getParcoursById(String id) async {
    try {
      final doc = await parcoursCollection.doc(id).get();
      if (doc.exists) {
        return _parcoursFromSnapshot(doc);
      }
      return null;
    } catch (e) {
      print('Erreur lors de la récupération du parcours: $e');
      return null;
    }
  }
  
  // Récupérer les parcours recommandés pour un mood donné
  Future<List<Parcours>> getParcoursRecommandes(String? mood) async {
    try {
      Query query = parcoursCollection.limit(10);
      
      if (mood != null && mood.isNotEmpty) {
        query = query.where('moodTag', isEqualTo: mood);
      }
      
      final snapshot = await query.get();
      return snapshot.docs.map((doc) => _parcoursFromSnapshot(doc)).toList();
    } catch (e) {
      print('Erreur lors de la récupération des parcours recommandés: $e');
      return [];
    }
  }
  
  // Convertir un snapshot Firestore en objet Parcours
  Parcours _parcoursFromSnapshot(DocumentSnapshot snapshot) {
    Map<String, dynamic> data = snapshot.data() as Map<String, dynamic>;
    
    // Convertir les étapes
    List<ParcoursEtape> etapes = [];
    if (data['etapes'] != null) {
      etapes = (data['etapes'] as List).map((etapeData) {
        return ParcoursEtape(
          id: etapeData['id'] ?? '',
          titre: etapeData['titre'] ?? '',
          description: etapeData['description'] ?? '',
          lieu: etapeData['lieu'] ?? '',
          adresse: etapeData['adresse'] ?? '',
          latitude: (etapeData['latitude'] ?? 0).toDouble(),
          longitude: (etapeData['longitude'] ?? 0).toDouble(),
          prix: (etapeData['prix'] ?? 0).toDouble(),
          heure: etapeData['heure'] ?? '',
          imageUrl: etapeData['imageUrl'] ?? '',
          tags: List<String>.from(etapeData['tags'] ?? []),
          icon: _getIconForTag(etapeData['tags'] != null && (etapeData['tags'] as List).isNotEmpty 
                ? (etapeData['tags'] as List).first 
                : null),
        );
      }).toList();
    }
    
    // Convertir le mood en couleur
    Color? moodColor;
    if (data['moodColor'] != null) {
      moodColor = Color(data['moodColor']);
    } else if (data['moodTag'] != null) {
      moodColor = _getMoodColor(data['moodTag']);
    }
    
    return Parcours(
      id: snapshot.id,
      titre: data['titre'] ?? '',
      description: data['description'] ?? '',
      budgetTotal: (data['budgetTotal'] ?? 0).toDouble(),
      createdAt: data['createdAt'] ?? DateTime.now().toString(),
      etapes: etapes,
      moodTag: data['moodTag'],
      moodColor: moodColor,
    );
  }
  
  // Méthode pour générer des parcours d'exemple
  List<Parcours> getParcoursExemples() {
    return [
      Parcours(
        id: 'parcours-1',
        titre: 'Chill & Saveurs',
        description: 'Un parcours pour profiter des saveurs béninoises tout en se relaxant',
        budgetTotal: 5000,
        createdAt: DateTime.now().toString(),
        moodTag: 'joyeux',
        moodColor: Color(0xFFFFD700),
        etapes: [
          ParcoursEtape(
            id: 'etape-1',
            titre: 'Brunch chez Le Privilège',
            description: 'Profitez d\'un brunch délicieux dans ce restaurant branché',
            lieu: 'Restaurant Le Privilège',
            adresse: '123 Rue du Commerce, Cotonou',
            latitude: 6.3676953,
            longitude: 2.4252507,
            prix: 2500,
            heure: '13h30',
            imageUrl: 'https://example.com/image1.jpg',
            tags: ['Restaurant', 'Brunch'],
            icon: Icons.restaurant,
          ),
          ParcoursEtape(
            id: 'etape-2',
            titre: 'Pause chill à la plage Obama',
            description: 'Détendez-vous au bord de l\'océan',
            lieu: 'Plage Obama',
            adresse: 'Plage de Fidjrossè, Cotonou',
            latitude: 6.3556953,
            longitude: 2.4052507,
            prix: 0,
            heure: '15h00',
            imageUrl: 'https://example.com/image2.jpg',
            tags: ['Plage', 'Gratuit'],
            icon: Icons.beach_access,
          ),
          ParcoursEtape(
            id: 'etape-3',
            titre: 'Glace artisanale chez Léonidas',
            description: 'Dégustez les meilleures glaces de la ville',
            lieu: 'Glacerie Léonidas',
            adresse: '45 Avenue des Palmiers, Cotonou',
            latitude: 6.3696953,
            longitude: 2.4352507,
            prix: 1500,
            heure: '17h00',
            imageUrl: 'https://example.com/image3.jpg',
            tags: ['Dessert', 'Glacerie'],
            icon: Icons.icecream,
          ),
        ],
      ),
      Parcours(
        id: 'parcours-2',
        titre: 'Ambiance & Culture',
        description: 'Une journée riche en découvertes culturelles et gastronomiques',
        budgetTotal: 4000,
        createdAt: DateTime.now().toString(),
        moodTag: 'curieux',
        moodColor: Color(0xFF9370DB),
        etapes: [
          ParcoursEtape(
            id: 'etape-1',
            titre: 'Exposition à la Fondation Zinsou',
            description: 'Découvrez l\'art contemporain africain',
            lieu: 'Fondation Zinsou',
            adresse: '111 Rue de la Culture, Cotonou',
            latitude: 6.3628953,
            longitude: 2.4192507,
            prix: 1000,
            heure: '13h00',
            imageUrl: 'https://example.com/image4.jpg',
            tags: ['Art', 'Culture'],
            icon: Icons.museum,
          ),
          ParcoursEtape(
            id: 'etape-2',
            titre: 'Déjeuner street-food local',
            description: 'Goûtez au délicieux Bohnon, spécialité locale',
            lieu: 'Marché Dantokpa',
            adresse: 'Marché Dantokpa, Cotonou',
            latitude: 6.3701953,
            longitude: 2.4232507,
            prix: 1500,
            heure: '14h30',
            imageUrl: 'https://example.com/image5.jpg',
            tags: ['Street-food', 'Local'],
            icon: Icons.fastfood,
          ),
          ParcoursEtape(
            id: 'etape-3',
            titre: 'Concert gratuit au Canal Olympia',
            description: 'Profitez d\'un concert live en plein air',
            lieu: 'Canal Olympia',
            adresse: '78 Boulevard de la Marina, Cotonou',
            latitude: 6.3721953,
            longitude: 2.4302507,
            prix: 0,
            heure: '16h00',
            imageUrl: 'https://example.com/image6.jpg',
            tags: ['Concert', 'Gratuit'],
            icon: Icons.music_note,
          ),
        ],
      ),
    ];
  }
  
  // Méthode pour obtenir une icône basée sur un tag
  IconData? _getIconForTag(String? tag) {
    if (tag == null) return Icons.place;
    
    switch (tag.toLowerCase()) {
      case 'restaurant':
      case 'brunch':
      case 'dîner':
        return Icons.restaurant;
      case 'plage':
        return Icons.beach_access;
      case 'dessert':
      case 'glacerie':
      case 'pâtisserie':
        return Icons.icecream;
      case 'art':
      case 'culture':
      case 'exposition':
      case 'musée':
        return Icons.museum;
      case 'street-food':
      case 'local':
      case 'food':
        return Icons.fastfood;
      case 'concert':
      case 'musique':
        return Icons.music_note;
      case 'café':
        return Icons.coffee;
      case 'shopping':
      case 'boutique':
        return Icons.shopping_bag;
      case 'bar':
      case 'lounge':
        return Icons.local_bar;
      case 'sport':
      case 'fitness':
        return Icons.fitness_center;
      case 'nature':
      case 'parc':
        return Icons.park;
      case 'cinéma':
      case 'film':
        return Icons.movie;
      default:
        return Icons.place;
    }
  }
  
  // Méthode pour obtenir une couleur basée sur une humeur
  Color _getMoodColor(String mood) {
    switch (mood.toLowerCase()) {
      case 'joyeux':
        return Color(0xFFFFD700); // Or
      case 'énergique':
        return Color(0xFFFF4500); // Orange-rouge
      case 'calme':
        return Color(0xFF6495ED); // Bleu clair
      case 'curieux':
        return Color(0xFF9370DB); // Violet
      case 'fatigué':
        return Color(0xFF778899); // Gris-bleu
      case 'festif':
        return Color(0xFFFF69B4); // Rose
      case 'gourmand':
        return Color(0xFFC71585); // Magenta
      case 'stressé':
        return Color(0xFF708090); // Gris ardoise
      case 'romantique':
        return Color(0xFFE53935); // Rouge
      case 'aventureux':
        return Color(0xFF43A047); // Vert
      default:
        return Color(0xFF6C4BFB); // Violet par défaut (couleur primaire)
    }
  }
}
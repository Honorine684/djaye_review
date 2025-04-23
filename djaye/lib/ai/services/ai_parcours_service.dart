import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/ai/services/tags_data_complete.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:djaye/ai/services/ai_service.dart'; // Ajustez le chemin selon votre structure
import 'package:flutter/material.dart';

class AIParcoursService {
  final AiService _aiService = AiService();
  final PlaceService _placeService = PlaceService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Génère un parcours personnalisé basé sur une requête vocale
  Future<Map<String, dynamic>> generateParcoursFromVoiceQuery(String voiceQuery) async {
    try {
      // 1. Analyser la requête vocale
      final queryAnalysis = await _aiService.analyzeUserRequest(voiceQuery);
      
      if (queryAnalysis.containsKey('error')) {
        print('Erreur lors de l\'analyse de la requête: ${queryAnalysis['error']}');
      }
      
      // 2. Récupérer les paramètres
      final double budget = (queryAnalysis['budget'] as num).toDouble();
      final String location = queryAnalysis['location'] ?? 'Cotonou';
      
      // 3. Déterminer l'humeur
      String mood = queryAnalysis['mood'] ?? '';
      if (mood.isEmpty) {
        // Utiliser l'humeur actuelle de l'utilisateur ou une valeur par défaut
        mood = await MoodService.getCurrentMood() ?? 'Joyeux';
      }
      
      // 4. Récupérer les lieux correspondants
      List<Map<String, dynamic>> availablePlaces = [];
      
      // 4.1 Récupérer les lieux par tags d'humeur
      final List<String> moodTags = TagsData.getTagsForMood(mood);
      if (moodTags.isNotEmpty) {
        final placeDocs = await _placeService.getLieuxByTags(moodTags, limit: 15);
        for (var doc in placeDocs) {
          final data = doc.data() as Map<String, dynamic>;
          availablePlaces.add({
            'id': doc.id,
            ...data,
            'type': 'place',
          });
        }
      }
      
      // 4.2 Si un type d'activité est spécifié, ajouter des lieux de ce type
      final activityType = queryAnalysis['activity_type'];
      if (activityType != null && activityType.isNotEmpty) {
        try {
          // Chercher la catégorie correspondante
          final categorySnapshot = await _firestore
              .collection('categories')
              .where('nom', isEqualTo: activityType)
              .limit(1)
              .get();
          
          if (categorySnapshot.docs.isNotEmpty) {
            final categoryId = categorySnapshot.docs.first.id;
            
            // Récupérer les lieux de cette catégorie
            final placeSnapshot = await _firestore
                .collection('lieux')
                .where('categorieId', isEqualTo: categoryId)
                .where('visibilite', isEqualTo: true)
                .limit(10)
                .get();
            
            for (var doc in placeSnapshot.docs) {
              final data = doc.data();
              // Vérifier si ce lieu n'est pas déjà dans la liste
              if (!availablePlaces.any((place) => place['id'] == doc.id)) {
                availablePlaces.add({
                  'id': doc.id,
                  ...data,
                  'type': 'place',
                });
              }
            }
          }
        } catch (e) {
          print('Erreur lors de la recherche par type d\'activité: $e');
        }
      }
      
      // 4.3 Ajouter des événements si disponibles
      try {
        final eventSnapshot = await _firestore
            .collection('evenements')
            .where('ville', isEqualTo: location)
            .where('visibilite', isEqualTo: true)
            .limit(5)
            .get();
        
        for (var doc in eventSnapshot.docs) {
          final data = doc.data();
          availablePlaces.add({
            'id': doc.id,
            ...data,
            'type': 'event',
          });
        }
      } catch (e) {
        print('Erreur lors de la récupération des événements: $e');
      }
      
      // 5. Si nous avons trop peu de lieux, ajouter des lieux populaires
      if (availablePlaces.length < 8) {
        try {
          final popularPlacesSnapshot = await _firestore
              .collection('lieux')
              .where('ville', isEqualTo: location)
              .where('visibilite', isEqualTo: true)
              .orderBy('views', descending: true)
              .limit(10)
              .get();
          
          for (var doc in popularPlacesSnapshot.docs) {
            final data = doc.data();
            // Vérifier si ce lieu n'est pas déjà dans la liste
            if (!availablePlaces.any((place) => place['id'] == doc.id)) {
              availablePlaces.add({
                'id': doc.id,
                ...data,
                'type': 'place',
              });
            }
          }
        } catch (e) {
          print('Erreur lors de la récupération des lieux populaires: $e');
        }
      }
      
      // Si nous n'avons trouvé aucun lieu, c'est un problème
      if (availablePlaces.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun lieu trouvé pour votre demande. Veuillez essayer avec d\'autres critères.',
        };
      }
      
      // 6. Générer le parcours avec l'IA
      final aiResult = await _aiService.generateParcours(
        query: voiceQuery,
        mood: mood,
        budget: budget,
        location: location,
        availablePlaces: availablePlaces,
      );
      
      if (aiResult.containsKey('error') || aiResult['parcours'] == null) {
        return {
          'success': false,
          'message': 'Erreur lors de la génération du parcours',
          'error': aiResult['error'] ?? 'Résultat vide',
        };
      }
      
      // 7. Transformer le résultat en un objet Parcours
      final parcoursData = aiResult['parcours'];
      
      List<ParcoursEtape> etapes = [];
      double totalBudget = 0;
      
      for (var etapeData in parcoursData['etapes']) {
        String id = etapeData['id'] ?? '';
        String titre = etapeData['titre'] ?? '';
        String heure = etapeData['heure'] ?? '';
        String description = etapeData['raison'] ?? '';
        double prix = etapeData['prix'] != null ? (etapeData['prix'] as num).toDouble() : 0.0;
        
        // Récupérer les détails complets du lieu si possible
        Map<String, dynamic>? lieuDetails;
        try {
          lieuDetails = await _placeService.getLieuById(id);
        } catch (e) {
          print('Lieu non trouvé: $id');
        }
        
        // Mettre à jour le budget total
        totalBudget += prix;
        
        etapes.add(ParcoursEtape(
          id: id,
          titre: titre,
          description: description,
          lieu: lieuDetails?['nom'] ?? titre,
          adresse: lieuDetails?['adresse'] ?? '',
          latitude: lieuDetails?['latitude'] ?? 0.0,
          longitude: lieuDetails?['longitude'] ?? 0.0,
          prix: prix,
          heure: heure,
          imageUrl: lieuDetails?['photoCouverture'] ?? '',
          tags: lieuDetails?['tags'] != null ? List<String>.from(lieuDetails?['tags']) : [],
          icon: _getIconForCategory(lieuDetails?['categorieNom'] ?? ''),
        ));
      }
      
      // 8. Créer l'objet Parcours complet
      final parcours = Parcours(
        id: 'ai-generated-${DateTime.now().millisecondsSinceEpoch}',
        titre: parcoursData['titre'] ?? 'Parcours personnalisé',
        description: parcoursData['description'] ?? 'Parcours généré en fonction de votre demande',
        budgetTotal: totalBudget,
        createdAt: DateTime.now().toIso8601String(),
        etapes: etapes,
        moodTag: mood,
        moodColor: _getMoodColor(mood),
      );
      
      return {
        'success': true,
        'message': 'Parcours généré avec succès',
        'parcours': parcours,
        'query_analysis': queryAnalysis,
      };
    } catch (e) {
      print('Erreur dans AIParcoursService: $e');
      return {
        'success': false,
        'message': 'Une erreur est survenue lors de la génération du parcours',
        'error': e.toString(),
      };
    }
  }
  
  // Déterminer l'icône appropriée pour une catégorie
  IconData? _getIconForCategory(String category) {
    if (category.isEmpty) return Icons.place;
    
    switch (category.toLowerCase()) {
      case 'restaurant':
        return Icons.restaurant;
      case 'bar':
      case 'bar & lounge':
        return Icons.local_bar;
      case 'plage':
        return Icons.beach_access;
      case 'musée':
        return Icons.museum;
      case 'boutique':
        return Icons.shopping_bag;
      case 'parc':
        return Icons.park;
      case 'hôtel':
        return Icons.hotel;
      case 'café':
        return Icons.coffee;
      case 'sport':
        return Icons.sports;
      case 'concert':
      case 'spectacle':
        return Icons.music_note;
      case 'exposition':
        return Icons.palette;
      case 'festival':
        return Icons.celebration;
      case 'marché':
        return Icons.store;
      default:
        return Icons.place;
    }
  }
  
  // Obtenir la couleur correspondant à une humeur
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
        return Color(0xFF6C4BFB); // Violet Djaye (par défaut)
    }
  }
}
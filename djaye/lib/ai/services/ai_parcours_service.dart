import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/ai/services/tags_data_complete.dart';
import 'package:djaye/ai/services/unified_ai_service.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';

class AIParcoursService {
  final UnifiedAIService _aiService = UnifiedAIService.instance;
  final PlaceService _placeService = PlaceService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Map<String, dynamic>> generateParcoursFromVoiceQuery(
      String voiceQuery) async {
    try {
      final queryAnalysis = await _aiService.analyzeUserRequest(voiceQuery);
      //print(queryAnalysis); exit(0);
      if (queryAnalysis.containsKey('error')) {
        print(
            'Erreur lors de l\'analyse de la requête: ${queryAnalysis['error']}');
      }

      final double budget = (queryAnalysis['budget'] as num).toDouble();
      final String location = queryAnalysis['location'] ?? 'Cotonou';

      String mood = queryAnalysis['mood'] ?? '';
      if (mood.isEmpty) {
        mood = await MoodService.getCurrentMood() ?? 'Joyeux';
      }

      List<Map<String, dynamic>> availablePlaces = [];

      final List<String> moodTags = TagsData.getTagsForMood(mood);
      if (moodTags.isNotEmpty) {
        final placeDocs =
            await _placeService.getLieuxByTags(moodTags, limit: 15);
        for (var doc in placeDocs) {
          final data = doc.data() as Map<String, dynamic>;
          availablePlaces.add({
            'id': doc.id,
            ...data,
            'type': 'place',
          });
        }
      }

      final activityType = queryAnalysis['activity_type'];
      if (activityType != null && activityType.isNotEmpty) {
        try {
          final categorySnapshot = await _firestore
              .collection('categories')
              .where('nom', isEqualTo: _fixEncoding(activityType))
              .limit(1)
              .get();

          if (categorySnapshot.docs.isNotEmpty) {
            final categoryId = categorySnapshot.docs.first.id;

            final placeSnapshot = await _firestore
                .collection('lieux')
                .where('categorieId', isEqualTo: categoryId)
                .where('visibilite', isEqualTo: true)
                .limit(10)
                .get();

            for (var doc in placeSnapshot.docs) {
              final data = doc.data();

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

      if (availablePlaces.isEmpty) {
        return {
          'success': false,
          'message':
              'Aucun lieu trouvé pour votre demande. Veuillez essayer avec d\'autres critères.',
        };
      }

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

      final parcoursData = aiResult['parcours'];

      List<ParcoursEtape> etapes = [];
      double totalBudget = 0;

      for (var etapeData in parcoursData['etapes']) {
        String id = etapeData['id'] ?? '';
        // Correction des chaînes de caractères
        String titre = _fixEncoding(etapeData['titre'] ?? '');
        String heure = _fixEncoding(etapeData['heure'] ?? '');
        String description = _fixEncoding(etapeData['raison'] ?? '');
        double prix = etapeData['prix'] != null
            ? (etapeData['prix'] as num).toDouble()
            : 0.0;

        Map<String, dynamic>? lieuDetails;
        try {
          lieuDetails = await _placeService.getLieuById(id);
        } catch (e) {
          print('Lieu non trouvé: $id');
        }

        final geoPoint = lieuDetails!['position'] as GeoPoint;
        final latitude = geoPoint.latitude;
        final longitude = geoPoint.longitude;

        totalBudget += prix;

        etapes.add(ParcoursEtape(
          id: id,
          titre: titre,
          description: description,
          // Correction des autres chaînes de caractères
          lieu: _fixEncoding(lieuDetails['nom'] ?? titre),
          adresse: _fixEncoding(lieuDetails['adresse'] ?? ''),
          latitude: latitude,
          longitude: longitude,
          prix: prix,
          heure: heure,
          imageUrl: lieuDetails['photoCouverture'] ?? '',
          tags: lieuDetails['tags'] != null
              ? List<String>.from(lieuDetails['tags'].map((tag) => _fixEncoding(tag)))
              : [],
          icon: getIconForCategory(_fixEncoding(lieuDetails['categorieNom'] ?? '')),
        ));
      }

      // Correction du titre et de la description du parcours
      final parcours = Parcours(
        id: 'ai-generated-${DateTime.now().millisecondsSinceEpoch}',
        titre: _fixEncoding(parcoursData['titre'] ?? 'Parcours personnalisé'),
        description: _fixEncoding(parcoursData['description'] ??
            'Parcours généré en fonction de votre demande'),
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

  // Fonction utilitaire pour corriger les problèmes d'encodage
  String _fixEncoding(String text) {
    // Vérifie si la chaîne semble contenir des caractères mal encodés
    if (text.contains('Ã©') || text.contains('Ã¨') || 
        text.contains('Ã»') || text.contains('Ã®') ||
        text.contains('Ã´') || text.contains('Ã»') ||
        text.contains('Ã§') || text.contains('Ã ')) {
      try {
        // Tente de décoder la chaîne
        List<int> bytes = [];
        for (int i = 0; i < text.length; i++) {
          bytes.add(text.codeUnitAt(i));
        }
        // Décode les octets en UTF-8
        return utf8.decode(bytes, allowMalformed: true);
      } catch (e) {
        print('Erreur lors de la correction de l\'encodage: $e');
        return text; // Retourne le texte original en cas d'erreur
      }
    }
    return text; // Retourne le texte inchangé s'il ne semble pas mal encodé
  }

  IconData? getIconForCategory(String category) {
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

  Color _getMoodColor(String mood) {
    switch (mood.toLowerCase()) {
      case 'joyeux':
        return Color(0xFFFFD700);
      case 'énergique':
        return Color(0xFFFF4500);
      case 'calme':
        return Color(0xFF6495ED);
      case 'curieux':
        return Color(0xFF9370DB);
      case 'fatigué':
        return Color(0xFF778899);
      case 'festif':
        return Color(0xFFFF69B4);
      case 'gourmand':
        return Color(0xFFC71585);
      case 'stressé':
        return Color(0xFF708090);
      case 'romantique':
        return Color(0xFFE53935);
      case 'aventureux':
        return Color(0xFF43A047);
      default:
        return Color(0xFF6C4BFB);
    }
  }
  
  // Méthode pour obtenir le nom du provider actuel
  Future<String> getCurrentAIProviderName() async {
    return await _aiService.getCurrentProviderName();
  }
}
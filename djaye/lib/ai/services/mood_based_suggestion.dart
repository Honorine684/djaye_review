import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/ai/services/tags_data_complete.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class RecommendationService {
  final PlaceService _placeService = PlaceService();
  
  
  Future<List<Map<String, dynamic>>> getRecommendationsByMood(String mood, {int limit = 10}) async {
    try {
      
      List<String> moodTags = TagsData.getTagsForMood(mood);
      
      if (moodTags.isEmpty) {
        return [];
      }
      
      
      final List<DocumentSnapshot> docs = await _placeService.getLieuxByTags(moodTags, limit: limit);
      
      
      return docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
          'matchingTags': _getMatchingTags(data['tags'] as List<dynamic>? ?? [], moodTags),
          'relevanceScore': _calculateRelevanceScore(data['tags'] as List<dynamic>? ?? [], moodTags),
        };
      }).toList()
        
        ..sort((a, b) => (b['relevanceScore'] as double).compareTo(a['relevanceScore'] as double));
    } catch (e) {
      print('Erreur lors de la recommandation: $e');
      return [];
    }
  }
  
  
  Future<List<Map<String, dynamic>>> getRecommendationsForCurrentMood({int limit = 10}) async {
    final currentMood = await MoodService.getCurrentMood();
    if (currentMood == null) {
      return []; 
    }
    
    return getRecommendationsByMood(currentMood, limit: limit);
  }
  
  
  Future<List<Map<String, dynamic>>> getRecommendationsByBudget(
    double budget, 
    {String? mood, int limit = 10}
  ) async {
    try {
      
      List<Map<String, dynamic>> recommendations = [];
      
      if (mood != null) {
        recommendations = await getRecommendationsByMood(mood, limit: 20); 
      } else {
        
        final QuerySnapshot snapshot = await FirebaseFirestore.instance
            .collection('lieux')
            .limit(20)
            .get();
            
        recommendations = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {
            'id': doc.id,
            ...data,
          };
        }).toList();
      }
      
      
      final filteredByBudget = recommendations.where((lieu) {
        
        if (lieu.containsKey('prixEntree') && lieu['prixEntree'] is num) {
          return (lieu['prixEntree'] as num) <= budget;
        }
        
        
        if (lieu.containsKey('prixMinimum') && lieu['prixMinimum'] is num) {
          return (lieu['prixMinimum'] as num) <= budget;
        }
        
        
        return true;
      }).toList();
      
      
      if (filteredByBudget.length > limit) {
        return filteredByBudget.sublist(0, limit);
      }
      
      return filteredByBudget;
    } catch (e) {
      print('Erreur lors de la recommandation par budget: $e');
      return [];
    }
  }
  
  
  Future<Map<String, dynamic>> generatePathByMoodAndBudget(
    String mood,
    double budget,
    {String? location, int maxPlaces = 3}
  ) async {
    try {
      
      final recommendations = await getRecommendationsByBudget(budget, mood: mood, limit: 10);
      
      if (recommendations.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun lieu trouvé pour cette humeur et ce budget',
          'places': [],
          'totalCost': 0.0,
        };
      }
      
      
      
      
      
      
      double totalCost = 0.0;
      List<Map<String, dynamic>> selectedPlaces = [];
      
      for (var place in recommendations) {
        final placeCost = _getPlaceCost(place);
        
        if (totalCost + placeCost <= budget && selectedPlaces.length < maxPlaces) {
          selectedPlaces.add(place);
          totalCost += placeCost;
        }
        
        if (selectedPlaces.length >= maxPlaces) {
          break;
        }
      }
      
      return {
        'success': true,
        'message': 'Parcours généré avec succès',
        'places': selectedPlaces,
        'totalCost': totalCost,
        'mood': mood,
        'budget': budget,
        'remainingBudget': budget - totalCost,
      };
    } catch (e) {
      print('Erreur lors de la génération de parcours: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la génération du parcours',
        'error': e.toString(),
      };
    }
  }
  
  
  
  
  double _calculateRelevanceScore(List<dynamic> placeTags, List<String> moodTags) {
    if (placeTags.isEmpty || moodTags.isEmpty) return 0.0;
    
    
    final placeTagsStr = placeTags.map((tag) => tag.toString()).toList();
    
    
    int matchingCount = 0;
    for (var tag in placeTagsStr) {
      if (moodTags.contains(tag)) {
        matchingCount++;
      }
    }
    
    
    return matchingCount / moodTags.length;
  }
  
  
  List<String> _getMatchingTags(List<dynamic> placeTags, List<String> moodTags) {
    final placeTagsStr = placeTags.map((tag) => tag.toString()).toList();
    return placeTagsStr.where((tag) => moodTags.contains(tag)).toList();
  }
  
  
  double _getPlaceCost(Map<String, dynamic> place) {
    
    if (place.containsKey('prixEntree') && place['prixEntree'] is num) {
      return (place['prixEntree'] as num).toDouble();
    }
    
    
    if (place.containsKey('prixMinimum') && place['prixMinimum'] is num) {
      return (place['prixMinimum'] as num).toDouble();
    }
    
    
    return 0.0;
  }
}
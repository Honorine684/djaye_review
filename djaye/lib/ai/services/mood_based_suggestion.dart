import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/ai/services/tags_data_complete.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class RecommendationService {
  final PlaceService _placeService = PlaceService();
  
  /// Recommande des lieux en fonction de l'humeur de l'utilisateur
  Future<List<Map<String, dynamic>>> getRecommendationsByMood(String mood, {int limit = 10}) async {
    try {
      // Récupérer les tags associés à cette humeur
      List<String> moodTags = TagsData.getTagsForMood(mood);
      
      if (moodTags.isEmpty) {
        return [];
      }
      
      // Utiliser ces tags pour trouver des lieux correspondants
      final List<DocumentSnapshot> docs = await _placeService.getLieuxByTags(moodTags, limit: limit);
      
      // Convertir les DocumentSnapshot en Maps
      return docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
          'matchingTags': _getMatchingTags(data['tags'] as List<dynamic>? ?? [], moodTags),
          'relevanceScore': _calculateRelevanceScore(data['tags'] as List<dynamic>? ?? [], moodTags),
        };
      }).toList()
        // Trier par score de pertinence décroissant
        ..sort((a, b) => (b['relevanceScore'] as double).compareTo(a['relevanceScore'] as double));
    } catch (e) {
      print('Erreur lors de la recommandation: $e');
      return [];
    }
  }
  
  /// Recommande des lieux en fonction de l'humeur actuelle de l'utilisateur
  Future<List<Map<String, dynamic>>> getRecommendationsForCurrentMood({int limit = 10}) async {
    final currentMood = await MoodService.getCurrentMood();
    if (currentMood == null) {
      return []; // Aucune humeur définie
    }
    
    return getRecommendationsByMood(currentMood, limit: limit);
  }
  
  /// Recommande des lieux en fonction du budget de l'utilisateur
  Future<List<Map<String, dynamic>>> getRecommendationsByBudget(
    double budget, 
    {String? mood, int limit = 10}
  ) async {
    try {
      // Si une humeur est spécifiée, commencer par filtrer par humeur
      List<Map<String, dynamic>> recommendations = [];
      
      if (mood != null) {
        recommendations = await getRecommendationsByMood(mood, limit: 20); // Plus large pour filtrer ensuite
      } else {
        // Récupérer tous les lieux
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
      
      // Filtrer par budget
      final filteredByBudget = recommendations.where((lieu) {
        // Vérifier si le lieu a un prix d'entrée
        if (lieu.containsKey('prixEntree') && lieu['prixEntree'] is num) {
          return (lieu['prixEntree'] as num) <= budget;
        }
        
        // Vérifier si le lieu a une fourchette de prix
        if (lieu.containsKey('prixMinimum') && lieu['prixMinimum'] is num) {
          return (lieu['prixMinimum'] as num) <= budget;
        }
        
        // Par défaut, inclure le lieu (prix inconnu)
        return true;
      }).toList();
      
      // Limiter le nombre de résultats
      if (filteredByBudget.length > limit) {
        return filteredByBudget.sublist(0, limit);
      }
      
      return filteredByBudget;
    } catch (e) {
      print('Erreur lors de la recommandation par budget: $e');
      return [];
    }
  }
  
  /// Génère un parcours complet en fonction de l'humeur et du budget
  Future<Map<String, dynamic>> generatePathByMoodAndBudget(
    String mood,
    double budget,
    {String? location, int maxPlaces = 3}
  ) async {
    try {
      // Obtenir des recommandations basées sur l'humeur et le budget
      final recommendations = await getRecommendationsByBudget(budget, mood: mood, limit: 10);
      
      if (recommendations.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun lieu trouvé pour cette humeur et ce budget',
          'places': [],
          'totalCost': 0.0,
        };
      }
      
      // Algorithme simple pour créer un parcours:
      // 1. Trier les lieux par pertinence (déjà fait)
      // 2. Prendre au maximum maxPlaces lieux
      // 3. Assurer que le coût total ne dépasse pas le budget
      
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
  
  // Méthodes utilitaires privées
  
  /// Calcule la pertinence d'un lieu pour une humeur donnée
  double _calculateRelevanceScore(List<dynamic> placeTags, List<String> moodTags) {
    if (placeTags.isEmpty || moodTags.isEmpty) return 0.0;
    
    // Convertir les tags du lieu en String
    final placeTagsStr = placeTags.map((tag) => tag.toString()).toList();
    
    // Compter le nombre de tags correspondants
    int matchingCount = 0;
    for (var tag in placeTagsStr) {
      if (moodTags.contains(tag)) {
        matchingCount++;
      }
    }
    
    // Calculer le score comme un pourcentage de correspondance
    return matchingCount / moodTags.length;
  }
  
  /// Retourne la liste des tags correspondants entre un lieu et une humeur
  List<String> _getMatchingTags(List<dynamic> placeTags, List<String> moodTags) {
    final placeTagsStr = placeTags.map((tag) => tag.toString()).toList();
    return placeTagsStr.where((tag) => moodTags.contains(tag)).toList();
  }
  
  /// Retourne le coût estimé d'un lieu
  double _getPlaceCost(Map<String, dynamic> place) {
    // Utiliser le prix d'entrée s'il est défini
    if (place.containsKey('prixEntree') && place['prixEntree'] is num) {
      return (place['prixEntree'] as num).toDouble();
    }
    
    // Sinon, utiliser le prix minimum s'il est défini
    if (place.containsKey('prixMinimum') && place['prixMinimum'] is num) {
      return (place['prixMinimum'] as num).toDouble();
    }
    
    // Valeur par défaut si aucun prix n'est défini
    return 0.0;
  }
}
import 'package:djaye/ai/services/ai_provider_service.dart';
import 'package:djaye/ai/services/ai_service.dart';
import 'package:djaye/ai/services/gemini_service.dart';

class UnifiedAIService {
  final AiService _openaiService = AiService();
  final GeminiService _geminiService = GeminiService();
  final AIProviderService _providerService = AIProviderService.instance;
  
  // Singleton instance
  static UnifiedAIService? _instance;
  static UnifiedAIService get instance => _instance ??= UnifiedAIService._();
  
  // Private constructor
  UnifiedAIService._();

  // Méthode pour analyser la requête de l'utilisateur
  Future<Map<String, dynamic>> analyzeUserRequest(String query) async {
    final currentProvider = await _providerService.getCurrentProvider();
    
    try {
      switch (currentProvider) {
        case AIProvider.openai:
          return await _openaiService.analyzeUserRequest(query);
        case AIProvider.gemini:
          return await _geminiService.analyzeUserRequest(query);
      }
    } catch (e) {
      print('Erreur lors de l\'analyse avec ${AIProviderService.getProviderName(currentProvider)}: $e');
      // En cas d'échec, essayer avec l'autre provider
      try {
        final fallbackProvider = currentProvider == AIProvider.openai 
            ? AIProvider.gemini 
            : AIProvider.openai;
            
        print('Tentative avec provider de secours: ${AIProviderService.getProviderName(fallbackProvider)}');
        
        switch (fallbackProvider) {
          case AIProvider.openai:
            return await _openaiService.analyzeUserRequest(query);
          case AIProvider.gemini:
            return await _geminiService.analyzeUserRequest(query);
        }
      } catch (fallbackError) {
        print('Erreur avec le provider de secours: $fallbackError');
        // Renvoyer une réponse par défaut
        return {
          'error': e.toString(),
          'budget': 5000,
          'location': 'Cotonou',
          'mood': '',
          'activity_type': '',
          'time_of_day': 'aujourd\'hui',
          'people_count': 1
        };
      }
    }
  }
  
  // Méthode pour générer un parcours
  Future<Map<String, dynamic>> generateParcours({
    required String query,
    required String mood,
    required double budget,
    required String location,
    required List<Map<String, dynamic>> availablePlaces,
  }) async {
    final currentProvider = await _providerService.getCurrentProvider();
    
    try {
      switch (currentProvider) {
        case AIProvider.openai:
          return await _openaiService.generateParcours(
            query: query,
            mood: mood,
            budget: budget,
            location: location,
            availablePlaces: availablePlaces,
          );
        case AIProvider.gemini:
          return await _geminiService.generateParcours(
            query: query,
            mood: mood,
            budget: budget,
            location: location,
            availablePlaces: availablePlaces,
          );
      }
    } catch (e) {
      print('Erreur lors de la génération avec ${AIProviderService.getProviderName(currentProvider)}: $e');
      
      // En cas d'échec, essayer avec l'autre provider
      try {
        final fallbackProvider = currentProvider == AIProvider.openai 
            ? AIProvider.gemini 
            : AIProvider.openai;
            
        print('Tentative avec provider de secours: ${AIProviderService.getProviderName(fallbackProvider)}');
        
        switch (fallbackProvider) {
          case AIProvider.openai:
            return await _openaiService.generateParcours(
              query: query,
              mood: mood,
              budget: budget,
              location: location,
              availablePlaces: availablePlaces,
            );
          case AIProvider.gemini:
            return await _geminiService.generateParcours(
              query: query,
              mood: mood,
              budget: budget,
              location: location,
              availablePlaces: availablePlaces,
            );
        }
      } catch (fallbackError) {
        print('Erreur avec le provider de secours: $fallbackError');
        return {'error': e.toString(), 'parcours': null};
      }
    }
  }
  
  // Méthode pour obtenir le nom du provider actuel
  Future<String> getCurrentProviderName() async {
    final provider = await _providerService.getCurrentProvider();
    return AIProviderService.getProviderName(provider);
  }
  
  // Méthode pour changer le provider
  Future<void> setProvider(AIProvider provider) async {
    await _providerService.setProvider(provider);
  }
  
  // Méthode pour vérifier si les clés API sont configurées
  Future<Map<String, bool>> checkApiKeys() async {
    final openaiKey = _openaiService.apiKey;
    final geminiKey = _geminiService.apiKey;
    
    return {
      'openai': openaiKey.isNotEmpty,
      'gemini': geminiKey.isNotEmpty,
    };
  }
}

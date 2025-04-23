import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AiService {
  final String apiKey;
  final String baseUrl = 'https://api.openai.com/v1';
  
  AiService({String? apiKey}) : apiKey = apiKey ?? dotenv.env['OPENAI_API_KEY'] ?? '';
  
  /// Analyse une requête utilisateur pour en extraire les informations structurées
  Future<Map<String, dynamic>> analyzeUserRequest(String query) async {
    try {
      if (apiKey.isEmpty) {
        throw Exception('Clé API OpenAI non définie dans .env');
      }
      
      // Prompt pour l'analyse de la requête
      final prompt = '''
Analyse cette demande d'un utilisateur au Bénin et extrait les informations suivantes:

"$query"

Extrait et retourne uniquement ces informations:
1. Budget mentionné (en FCFA)
2. Ville ou lieu mentionné
3. Humeur ou ambiance recherchée (ex: joyeux, calme, festif, romantique, etc.)
4. Type d'activité recherchée (ex: restaurant, plage, musée, etc.)
5. Moment de la journée (matin, après-midi, soir, etc.)
6. Nombre de personnes

Renvoie ta réponse au format JSON avec cette structure:
{
  "budget": montant en FCFA (5000 si non spécifié),
  "location": "ville ou lieu" (ou "Cotonou" par défaut),
  "mood": "humeur principale identifiée" (ou "" si non identifiable),
  "activity_type": "type d'activité" (ou "" si non spécifié),
  "time_of_day": "moment de la journée" (ou "aujourd'hui" si non spécifié),
  "people_count": nombre (ou 1 si non spécifié)
}
''';
      
      // Appel à l'API OpenAI
      final response = await http.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system',
              'content': 'Tu es un assistant spécialisé dans l\'analyse de requêtes touristiques au Bénin.'
            },
            {
              'role': 'user',
              'content': prompt
            }
          ],
          'temperature': 0.3, // Température basse pour plus de précision
          'max_tokens': 500,
        }),
      );
      
      if (response.statusCode != 200) {
        throw Exception('Erreur API OpenAI: ${response.body}');
      }
      
      final jsonResponse = jsonDecode(response.body);
      final content = jsonResponse['choices'][0]['message']['content'];
      
      // Extraire le JSON de la réponse
      final jsonPattern = RegExp(r'{[\s\S]*}');
      final match = jsonPattern.firstMatch(content);
      
      if (match != null) {
        final jsonStr = match.group(0);
        return jsonDecode(jsonStr!);
      } else {
        throw Exception('Format de réponse invalide');
      }
    } catch (e) {
      print('Erreur lors de l\'analyse de la requête: $e');
      // Valeurs par défaut en cas d'erreur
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
  
  /// Génère un parcours personnalisé basé sur les lieux disponibles et les préférences
  Future<Map<String, dynamic>> generateParcours({
    required String query,
    required String mood,
    required double budget,
    required String location,
    required List<Map<String, dynamic>> availablePlaces,
  }) async {
    try {
      if (apiKey.isEmpty) {
        throw Exception('Clé API OpenAI non définie dans .env');
      }
      
      // Préparer un sous-ensemble de données pertinentes pour chaque lieu
      final simplifiedPlaces = availablePlaces.map((place) {
        return {
          'id': place['id'],
          'nom': place['nom'],
          'type': place['type'] ?? 'lieu',
          'categorie': place['categorieNom'] ?? '',
          'description': _truncateText(place['description'] ?? '', 100),
          'prix': place['prixEntree'] ?? place['prixMinimum'] ?? 0,
          'tags': place['tags'] ?? [],
          'adresse': place['adresse'] ?? '',
          'ville': place['ville'] ?? location,
        };
      }).toList();
      
      // Prompt pour la génération du parcours
      final prompt = '''
Je dois créer un parcours personnalisé pour un utilisateur au Bénin.

Demande de l'utilisateur: "$query"
Humeur/ambiance: $mood
Budget: $budget FCFA
Ville: $location

Voici les lieux disponibles:
${jsonEncode(simplifiedPlaces)}

Crée un parcours qui:
1. Respecte le budget total maximum de $budget FCFA
2. Correspond à l'humeur "$mood"
3. Inclut 2 à 4 étapes variées et cohérentes
4. Propose des horaires logiques pour chaque étape

Renvoie un JSON avec cette structure:
{
  "parcours": {
    "titre": "Titre créatif pour ce parcours",
    "description": "Description attrayante du parcours",
    "etapes": [
      {
        "id": "ID du lieu",
        "titre": "Nom de l'étape",
        "heure": "Horaire recommandé",
        "raison": "Pourquoi ce lieu correspond à la demande",
        "prix": prix en FCFA (numérique)
      }
    ],
    "budgetTotal": somme des prix des étapes (numérique),
    "dureeEstimee": "Durée estimée (ex: 4h)"
  }
}
''';
      
      // Appel à l'API OpenAI
      final response = await http.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo-1106', // Modèle avec JSON mode
          'messages': [
            {
              'role': 'system',
              'content': 'Tu es un expert en tourisme au Bénin, spécialisé dans la création de parcours personnalisés.'
            },
            {
              'role': 'user',
              'content': prompt
            }
          ],
          'temperature': 0.7,
          'response_format': {'type': 'json_object'},
          'max_tokens': 1000,
        }),
      );
      
      if (response.statusCode != 200) {
        throw Exception('Erreur API OpenAI: ${response.body}');
      }
      
      final jsonResponse = jsonDecode(response.body);
      final content = jsonResponse['choices'][0]['message']['content'];
      
      // Parser la réponse JSON
      return jsonDecode(content);
    } catch (e) {
      print('Erreur lors de la génération du parcours: $e');
      return {
        'error': e.toString(),
        'parcours': null
      };
    }
  }
  
  // Méthode utilitaire pour tronquer les textes trop longs
  String _truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
}
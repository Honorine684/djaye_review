import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class GeminiService {
  final String apiKey;
  final String baseUrl = 'https://generativelanguage.googleapis.com/v1';

  GeminiService({String? apiKey})
      : apiKey = apiKey ?? dotenv.env['GEMINI_API_KEY'] ?? '';

  Future<Map<String, dynamic>> generateText(String prompt, {String model = 'gemini-pro'}) async {
    try {
      if (apiKey.isEmpty) {
        throw Exception('Clé API Gemini non définie dans .env');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/models/$model:generateContent?key=$apiKey'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': prompt
                }
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 1000,
          }
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('Erreur API Gemini: ${response.body}');
      }

      final jsonResponse = jsonDecode(response.body);
      final generatedText = jsonResponse['candidates'][0]['content']['parts'][0]['text'];

      // Pour les réponses JSON, essayer de parser le texte généré en JSON
      if (prompt.toLowerCase().contains('json') || generatedText.trim().startsWith('{')) {
        try {
          // Essayer de trouver un objet JSON dans la réponse
          final jsonPattern = RegExp(r'{[\s\S]*}');
          final match = jsonPattern.firstMatch(generatedText);

          if (match != null) {
            final jsonStr = match.group(0);
            return jsonDecode(jsonStr!);
          }
          
          // Si pattern matching échoue, tenter de parser directement
          return jsonDecode(generatedText);
        } catch (e) {
          print('Erreur lors du parsing JSON: $e');
          // Retourner le texte brut en cas d'échec
          return {'text': generatedText};
        }
      }

      return {'text': generatedText};
    } catch (e) {
      print('Erreur dans GeminiService: $e');
      return {'error': e.toString()};
    }
  }

  // Analyse une requête utilisateur pour extraire des informations structurées
  Future<Map<String, dynamic>> analyzeUserRequest(String query) async {
    try {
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

      final result = await generateText(prompt);
      
      if (result.containsKey('error')) {
        throw Exception(result['error']);
      }
      
      if (result.containsKey('budget')) {
        // C'est déjà au format JSON
        return result;
      } else if (result.containsKey('text')) {
        // Extraction du JSON du texte
        final text = result['text'] as String;
        final jsonPattern = RegExp(r'{[\s\S]*}');
        final match = jsonPattern.firstMatch(text);

        if (match != null) {
          final jsonStr = match.group(0);
          return jsonDecode(jsonStr!);
        } else {
          throw Exception('Format de réponse invalide');
        }
      }
      
      // Valeurs par défaut en cas d'erreur
      return {
        'error': 'Format de réponse invalide',
        'budget': 5000,
        'location': 'Cotonou',
        'mood': '',
        'activity_type': '',
        'time_of_day': 'aujourd\'hui',
        'people_count': 1
      };
    } catch (e) {
      print('Erreur lors de l\'analyse de la requête: $e');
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
  
  // Génère un parcours personnalisé
  Future<Map<String, dynamic>> generateParcours({
    required String query,
    required String mood,
    required double budget,
    required String location,
    required List<Map<String, dynamic>> availablePlaces,
  }) async {
    try {
      if (apiKey.isEmpty) {
        throw Exception('Clé API Gemini non définie dans .env');
      }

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

      final result = await generateText(prompt);
      
      if (result.containsKey('error')) {
        return {'error': result['error'], 'parcours': null};
      }
      
      if (result.containsKey('parcours')) {
        // C'est déjà au format JSON
        return result;
      } else if (result.containsKey('text')) {
        // Extraction du JSON du texte
        final text = result['text'] as String;
        final jsonPattern = RegExp(r'{[\s\S]*}');
        final match = jsonPattern.firstMatch(text);

        if (match != null) {
          final jsonStr = match.group(0);
          return jsonDecode(jsonStr!);
        } else {
          throw Exception('Format de réponse invalide');
        }
      }
      
      return {'error': 'Format de réponse invalide', 'parcours': null};
    } catch (e) {
      print('Erreur lors de la génération du parcours: $e');
      return {'error': e.toString(), 'parcours': null};
    }
  }
  
  // Méthode utilitaire pour tronquer les textes trop longs
  String _truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
}

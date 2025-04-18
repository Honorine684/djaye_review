import 'package:shared_preferences/shared_preferences.dart';

class MoodService {
  static const String _moodKey = 'user_mood';
  static const String _moodTimestampKey = 'mood_timestamp';
  
  // Enregistrement de l'humeur de l'utilisateur
  static Future<void> saveMood(String mood) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_moodKey, mood);
    // Enregistrement du timestamp pour savoir quand l'humeur a été définie
    await prefs.setInt(_moodTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }
  
  // Récupération de l'humeur actuelle
  static Future<String?> getCurrentMood() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_moodKey);
  }
  
  // Fréquence de mise à jour (par exemple, une fois par jour)
  static Future<bool> shouldUpdateMood() async {
    final prefs = await SharedPreferences.getInstance();
    final lastTimestamp = prefs.getInt(_moodTimestampKey);
    
    if (lastTimestamp == null) {
      return true; // Jamais défini, donc à mettre à jour
    }
    
    final lastUpdate = DateTime.fromMillisecondsSinceEpoch(lastTimestamp);
    final now = DateTime.now();
    
    // Vérifier si la dernière mise à jour était un jour différent
    return lastUpdate.day != now.day || 
           lastUpdate.month != now.month || 
           lastUpdate.year != now.year;
  }
  
  // Récupération des suggestions adaptées selon l'humeur
  static Map<String, dynamic> getSuggestionsForMood(String mood) {
    switch (mood.toLowerCase()) {
      case 'joyeux':
        return {
          'places': ['Plages', 'Parcs d\'attractions', 'Festivals'],
          'activities': ['Randonnée', 'Visite touristique', 'Shopping'],
          'mood_color': 0xFFFFD700,
        };
      case 'énergique':
        return {
          'places': ['Salles de sport', 'Parcs naturels', 'Terrains sportifs'],
          'activities': ['Course', 'Cyclisme', 'Sports nautiques'],
          'mood_color': 0xFFFF4500,
        };
      case 'calme':
        return {
          'places': ['Cafés tranquilles', 'Bibliothèques', 'Jardins botaniques'],
          'activities': ['Lecture', 'Méditation', 'Promenade'],
          'mood_color': 0xFF6495ED,
        };
      case 'curieux':
        return {
          'places': ['Musées', 'Galeries d\'art', 'Sites historiques'],
          'activities': ['Expositions', 'Visites guidées', 'Ateliers créatifs'],
          'mood_color': 0xFF9370DB,
        };
      case 'fatigué':
        return {
          'places': ['Spas', 'Restaurants cosy', 'Cinémas'],
          'activities': ['Massage', 'Relaxation', 'Film'],
          'mood_color': 0xFF778899,
        };
      case 'festif':
        return {
          'places': ['Clubs', 'Bars', 'Salles de concert'],
          'activities': ['Danse', 'Concert', 'Fêtes'],
          'mood_color': 0xFFFF69B4,
        };
      case 'gourmand':
        return {
          'places': ['Restaurants gastronomiques', 'Marchés locaux', 'Food courts'],
          'activities': ['Dégustation', 'Cours de cuisine', 'Brunch'],
          'mood_color': 0xFFC71585,
        };
      case 'stressé':
        return {
          'places': ['Centres de bien-être', 'Parcs naturels', 'Lieux calmes'],
          'activities': ['Yoga', 'Respiration', 'Thérapie'],
          'mood_color': 0xFF708090,
        };
      case 'romantique':
        return {
          'places': ['Restaurants romantiques', 'Parcs fleuris', 'Plages au coucher du soleil'],
          'activities': ['Dîner aux chandelles', 'Balade en barque', 'Cinéma en plein air'],
          'mood_color': 0xFFE53935,
        };
      case 'nostalgique':
        return {
          'places': ['Lieux historiques', 'Vieux quartiers', 'Cafés traditionnels'],
          'activities': ['Visites guidées historiques', 'Marchés d\'antiquités', 'Cinémathèque'],
          'mood_color': 0xFF8D6E63,
        };
      case 'aventureux':
        return {
          'places': ['Parcs d\'aventure', 'Sentiers de randonnée', 'Sites d\'escalade'],
          'activities': ['Tyrolienne', 'Randonnée', 'Sports extrêmes'],
          'mood_color': 0xFF43A047,
        };
      case 'créatif':
        return {
          'places': ['Ateliers d\'art', 'Galeries', 'Espaces de coworking créatifs'],
          'activities': ['Ateliers créatifs', 'Expositions', 'Spectacles artistiques'],
          'mood_color': 0xFF5E35B1,
        };
      case 'social':
        return {
          'places': ['Bars à jeux', 'Événements communautaires', 'Marchés nocturnes'],
          'activities': ['Jeux de société', 'Soirées rencontres', 'Activités de groupe'],
          'mood_color': 0xFF039BE5,
        };
      case 'méditatif':
        return {
          'places': ['Temples', 'Centres de yoga', 'Jardins zen'],
          'activities': ['Yoga', 'Méditation guidée', 'Promenades contemplatives'],
          'mood_color': 0xFF00897B,
        };
      case 'productif':
        return {
          'places': ['Cafés avec wifi', 'Espaces de coworking', 'Bibliothèques modernes'],
          'activities': ['Ateliers professionnels', 'Networking', 'Conférences'],
          'mood_color': 0xFF3949AB,
        };
      case 'rêveur':
        return {
          'places': ['Points de vue panoramiques', 'Jardins féériques', 'Bibliothèques'],
          'activities': ['Observation des étoiles', 'Balades contemplatives', 'Festivals de lumières'],
          'mood_color': 0xFF8E24AA,
        };
      default:
        return {
          'places': ['Lieux populaires', 'Attractions touristiques', 'Parcs'],
          'activities': ['Exploration', 'Détente', 'Loisirs'],
          'mood_color': 0xFF6C4BFB, 
        };
    }
  }
}
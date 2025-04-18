class MoodUtils {
  static String getMoodEmoji(String? mood) {
    if (mood == null || mood.isEmpty) return '';
    
    switch (mood.toLowerCase()) {
      case 'joyeux': return '😊';
      case 'énergique': return '🔥';
      case 'calme': return '😌';
      case 'curieux': return '🤔';
      case 'fatigué': return '😴';
      case 'festif': return '🎉';
      case 'gourmand': return '😋';
      case 'stressé': return '😰';
      case 'romantique': return '❤️';
      case 'nostalgique': return '🥲';
      case 'aventureux': return '🧗';
      case 'créatif': return '🎨';
      case 'social': return '👥';
      case 'méditatif': return '🧘';
      case 'productif': return '💼';
      case 'rêveur': return '✨';
      default: return '😊';
    }
  }
  
  static int getMoodColor(String? mood) {
    if (mood == null || mood.isEmpty) return 0xFF6C4BFB; 
    
    switch (mood.toLowerCase()) {
      case 'joyeux': return 0xFFFFD700;
      case 'énergique': return 0xFFFF4500;
      case 'calme': return 0xFF6495ED;
      case 'curieux': return 0xFF9370DB;
      case 'fatigué': return 0xFF778899;
      case 'festif': return 0xFFFF69B4;
      case 'gourmand': return 0xFFC71585;
      case 'stressé': return 0xFF708090;
      case 'romantique': return 0xFFE53935;
      case 'nostalgique': return 0xFF8D6E63;
      case 'aventureux': return 0xFF43A047;
      case 'créatif': return 0xFF5E35B1;
      case 'social': return 0xFF039BE5;
      case 'méditatif': return 0xFF00897B;
      case 'productif': return 0xFF3949AB;
      case 'rêveur': return 0xFF8E24AA;
      default: return 0xFF6C4BFB;
    }
  }
  
  static String getMoodDescription(String? mood) {
    if (mood == null || mood.isEmpty) return '';
    
    switch (mood.toLowerCase()) {
      case 'joyeux': return 'Envie de célébrer';
      case 'énergique': return 'Prêt à bouger';
      case 'calme': return 'En quête de tranquillité';
      case 'curieux': return 'Envie de découvrir';
      case 'fatigué': return 'Besoin de repos';
      case 'festif': return 'Prêt à faire la fête';
      case 'gourmand': return 'Envie de bien manger';
      case 'stressé': return 'Besoin de décompresser';
      case 'romantique': return 'En quête d\'amour';
      case 'nostalgique': return 'Dans mes souvenirs';
      case 'aventureux': return 'Prêt pour l\'aventure';
      case 'créatif': return 'Envie de créer';
      case 'social': return 'Envie de rencontres';
      case 'méditatif': return 'En quête spirituelle';
      case 'productif': return 'Envie d\'accomplir';
      case 'rêveur': return 'Tête dans les nuages';
      default: return '';
    }
  }
  
  static List<Map<String, dynamic>> getAllMoods() {
    return [
      {'name': 'Joyeux', 'icon': '😊', 'color': 0xFFFFD700, 'description': 'Envie de célébrer'},
      {'name': 'Énergique', 'icon': '🔥', 'color': 0xFFFF4500, 'description': 'Prêt à bouger'},
      {'name': 'Calme', 'icon': '😌', 'color': 0xFF6495ED, 'description': 'En quête de tranquillité'},
      {'name': 'Curieux', 'icon': '🤔', 'color': 0xFF9370DB, 'description': 'Envie de découvrir'},
      {'name': 'Fatigué', 'icon': '😴', 'color': 0xFF778899, 'description': 'Besoin de repos'},
      {'name': 'Festif', 'icon': '🎉', 'color': 0xFFFF69B4, 'description': 'Prêt à faire la fête'},
      {'name': 'Gourmand', 'icon': '😋', 'color': 0xFFC71585, 'description': 'Envie de bien manger'},
      {'name': 'Stressé', 'icon': '😰', 'color': 0xFF708090, 'description': 'Besoin de décompresser'},
      {'name': 'Romantique', 'icon': '❤️', 'color': 0xFFE53935, 'description': 'En quête d\'amour'},
      {'name': 'Nostalgique', 'icon': '🥲', 'color': 0xFF8D6E63, 'description': 'Dans mes souvenirs'},
      {'name': 'Aventureux', 'icon': '🧗', 'color': 0xFF43A047, 'description': 'Prêt pour l\'aventure'},
      {'name': 'Créatif', 'icon': '🎨', 'color': 0xFF5E35B1, 'description': 'Envie de créer'},
      {'name': 'Social', 'icon': '👥', 'color': 0xFF039BE5, 'description': 'Envie de rencontres'},
      {'name': 'Méditatif', 'icon': '🧘', 'color': 0xFF00897B, 'description': 'En quête spirituelle'},
      {'name': 'Productif', 'icon': '💼', 'color': 0xFF3949AB, 'description': 'Envie d\'accomplir'},
      {'name': 'Rêveur', 'icon': '✨', 'color': 0xFF8E24AA, 'description': 'Tête dans les nuages'},
    ];
  }
}
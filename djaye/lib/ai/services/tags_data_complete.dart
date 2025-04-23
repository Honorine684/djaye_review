import 'package:flutter/material.dart';

class TagsData {
  static const List<Map<String, dynamic>> categories = [
    {
      'name': 'Ambiance',
      'icon': Icons.nightlife,
      'tags': [
        'Calme',
        'Animé',
        'Intime',
        'Festif',
        'Romantique',
        'Familial',
        'Branché',
        'Traditionnel',
        'Élégant',
        'Décontracté',
      ],
    },
    {
      'name': 'Activités',
      'icon': Icons.directions_run,
      'tags': [
        'Sport',
        'Culture',
        'Shopping',
        'Détente',
        'Gastronomie',
        'Musique',
        'Danse',
        'Jeux',
        'Art',
        'Nature',
      ],
    },
    {
      'name': 'Caractéristiques',
      'icon': Icons.category,
      'tags': [
        'Vue panoramique',
        'En plein air',
        'Climatisé',
        'Accès handicapés',
        'Wi-Fi gratuit',
        'Parking',
        'Terrasse',
        'Piscine',
        'Plage privée',
        'Prix abordable',
      ],
    },
    {
      'name': 'Spécificités locales',
      'icon': Icons.location_city,
      'tags': [
        'Cuisine béninoise',
        'Artisanat local',
        'Patrimoine historique',
        'Site naturel',
        'Produits locaux',
        'Festival saisonnier',
        'Musique traditionnelle',
        'Éco-responsable',
        'Communautaire',
        'Point de vue',
      ],
    },
  ];

  // Association des tags aux humeurs
  static Map<String, List<String>> moodTags = {
    'Joyeux': [
      'Animé',
      'Festif',
      'Musique',
      'Danse',
      'En plein air',
      'Familial',
      'Branché',
      'Vue panoramique',
    ],
    'Énergique': [
      'Sport',
      'Danse',
      'Festif',
      'Animé',
      'En plein air',
      'Prix abordable',
      'Branché',
      'Musique',
    ],
    'Calme': [
      'Calme',
      'Détente',
      'Nature',
      'Vue panoramique',
      'En plein air',
      'Spa',
      'Intime',
      'Terrasse',
    ],
    'Curieux': [
      'Culture',
      'Art',
      'Patrimoine historique',
      'Artisanat local',
      'Musique traditionnelle',
      'Site naturel',
      'Gastronomie',
      'Festival saisonnier',
    ],
    'Fatigué': [
      'Calme',
      'Détente',
      'Climatisé',
      'Confortable',
      'Spa',
      'Terrasse',
      'Vue panoramique',
      'Intime',
    ],
    'Festif': [
      'Festif',
      'Animé',
      'Danse',
      'Musique',
      'Branché',
      'Prix abordable',
      'Terrasse',
      'Climatisé',
    ],
    'Gourmand': [
      'Gastronomie',
      'Cuisine béninoise',
      'Produits locaux',
      'Terrasse',
      'Élégant',
      'Prix abordable',
      'Traditionnel',
      'Branché',
    ],
    'Stressé': [
      'Calme',
      'Détente',
      'Nature',
      'Vue panoramique',
      'Spa',
      'En plein air',
      'Intime',
      'Prix abordable',
    ],
    'Romantique': [
      'Romantique',
      'Intime',
      'Vue panoramique',
      'Élégant',
      'Terrasse',
      'Calme',
      'Gastronomie',
      'En plein air',
    ],
    'Nostalgique': [
      'Traditionnel',
      'Patrimoine historique',
      'Cuisine béninoise',
      'Artisanat local',
      'Musique traditionnelle',
      'Calme',
      'Intime',
      'Décontracté',
    ],
    'Aventureux': [
      'Sport',
      'Nature',
      'Site naturel',
      'En plein air',
      'Prix abordable',
      'Vue panoramique',
      'Éco-responsable',
      'Communautaire',
    ],
    'Créatif': [
      'Art',
      'Culture',
      'Artisanat local',
      'Festival saisonnier',
      'Musique',
      'Communautaire',
      'Branché',
      'Wi-Fi gratuit',
    ],
    'Social': [
      'Animé',
      'Festif',
      'Communautaire',
      'Familial',
      'Décontracté',
      'Jeux',
      'Prix abordable',
      'Terrasse',
    ],
    'Méditatif': [
      'Calme',
      'Nature',
      'Vue panoramique',
      'Site naturel',
      'En plein air',
      'Détente',
      'Éco-responsable',
      'Intime',
    ],
    'Productif': [
      'Wi-Fi gratuit',
      'Calme',
      'Climatisé',
      'Prix abordable',
      'Confortable',
      'Terrasse',
      'Vue panoramique',
      'Parking',
    ],
    'Rêveur': [
      'Vue panoramique',
      'Nature',
      'Site naturel',
      'Calme',
      'En plein air',
      'Intime',
      'Festival saisonnier',
      'Art',
    ],
  };

  // Récupérer les tags associés à une humeur
  static List<String> getTagsForMood(String mood) {
    return moodTags[mood] ?? [];
  }

  // Récupérer les humeurs associées à un tag
  static List<String> getMoodsForTag(String tag) {
    List<String> moods = [];
    moodTags.forEach((mood, tags) {
      if (tags.contains(tag)) {
        moods.add(mood);
      }
    });
    return moods;
  }
  
  // Obtenir tous les tags disponibles
  static List<String> getAllTags() {
    Set<String> allTags = {};
    
    for (var category in categories) {
      allTags.addAll(category['tags'] as List<String>);
    }
    
    return allTags.toList()..sort();
  }
}
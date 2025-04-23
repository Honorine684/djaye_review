import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'glassmorphic_icon.dart';

class CategoryIconsExample extends StatelessWidget {
  const CategoryIconsExample({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Définition des catégories avec leurs icônes et couleurs
    final List<Map<String, dynamic>> categories = [
      {
        'name': 'Restaurants',
        'icon': IonIcons.restaurant,
        'colors': [Color(0xFFFF5E7A), Color(0xFFFF9945)],
      },
      {
        'name': 'Bars',
        'icon': IonIcons.beer,
        'colors': [Color(0xFF36D1DC), Color(0xFF5B86E5)],
      },
      {
        'name': 'Plages',
        'icon': Icons.beach_access,
        'colors': [Color(0xFF00C9FF), Color(0xFF92FE9D)],
      },
      {
        'name': 'Musées',
        'icon': Icons.museum_outlined,
        'colors': [Color(0xFFB721FF), Color(0xFF21D4FD)],
      },
      {
        'name': 'Parcs',
        'icon': Icons.park,
        'colors': [Color(0xFF56AB2F), Color(0xFFA8E063)],
      },
      {
        'name': 'Hôtels',
        'icon': IonIcons.bed,
        'colors': [Color(0xFFFF8008), Color(0xFFFFC837)],
      },
      {
        'name': 'Sports',
        'icon': IonIcons.american_football,
        'colors': [Color(0xFFBC4E9C), Color(0xFFF80759)],
      },
      {
        'name': 'Shopping',
        'icon': Icons.shopping_bag,
        'colors': [Color(0xFF396AFC), Color(0xFF2948FF)],
      },
    ];

    return Scaffold(
      backgroundColor: Color(0xFF1A1625), // Fond sombre comme dans vos images
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Catégories',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 20),
              Expanded(
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 20,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    return GlassmorphicIconV2(
                      icon: categories[index]['icon'],
                      label: categories[index]['name'],
                      colors: categories[index]['colors'],
                      size: 70,
                      onTap: () {
                        // Action lorsqu'une catégorie est sélectionnée
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Catégorie ${categories[index]['name']} sélectionnée'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              // Exemple d'utilisation
            ],
          ),
        ),
      ),
    );
  }
}

// Implémentation à utiliser dans votre HomePage
class CategorySection extends StatelessWidget {
  const CategorySection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Liste des catégories avec leurs icônes et couleurs
    final List<Map<String, dynamic>> categories = [
      {
        'name': 'Restaurants',
        'icon': Icons.restaurant,
        'colors': [Color(0xFFFF5E7A), Color(0xFFFF9945)],
      },
      {
        'name': 'Bars',
        'icon': Icons.local_bar,
        'colors': [Color(0xFF36D1DC), Color(0xFF5B86E5)],
      },
      {
        'name': 'Plages',
        'icon': Icons.beach_access,
        'colors': [Color(0xFF00C9FF), Color(0xFF92FE9D)],
      },
      {
        'name': 'Musées',
        'icon': Icons.museum,
        'colors': [Color(0xFFB721FF), Color(0xFF21D4FD)],
      },
      {
        'name': 'Parcs',
        'icon': Icons.park,
        'colors': [Color(0xFF56AB2F), Color(0xFFA8E063)],
      },
      {
        'name': 'Hôtels',
        'icon': Icons.hotel,
        'colors': [Color(0xFFFF8008), Color(0xFFFFC837)],
      },
      {
        'name': 'Sports',
        'icon': Icons.sports,
        'colors': [Color(0xFFBC4E9C), Color(0xFFF80759)],
      },
      {
        'name': 'Shopping',
        'icon': Icons.shopping_bag,
        'colors': [Color(0xFF396AFC), Color(0xFF2948FF)],
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Explorer par catégorie',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 16),
          GridView.builder(
            physics: NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              childAspectRatio: 0.8,
              crossAxisSpacing: 10,
              mainAxisSpacing: 15,
            ),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              return GlassmorphicIconV2(
                icon: categories[index]['icon'],
                label: categories[index]['name'],
                colors: categories[index]['colors'],
                size: 70,
                onTap: () {
                  // Action lorsqu'une catégorie est sélectionnée
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Catégorie ${categories[index]['name']} sélectionnée'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

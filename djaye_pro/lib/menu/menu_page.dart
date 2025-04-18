
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';class MenuItem {
  final String name;
  final String description;
  final double price;
  final String category;
  final String imageUrl;

  MenuItem({
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.imageUrl,
  });
}

class MenuPage extends StatefulWidget {
  const MenuPage({Key? key}) : super(key: key);

  @override
  _MenuPageState createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> with SingleTickerProviderStateMixin {
  late List<MenuItem> menuItems;
  late AnimationController _controller;
  late Animation<double> _animation;
  
  final List<String> categories = ['Starters and Salads', 'Rice', 'Drinks'];
  final Random random = Random();

  @override
  void initState() {
    super.initState();
    
    // Initialisation des items du menu
    menuItems = [
      // Starters and Salads
      MenuItem(
        name: 'Tom Yum Goong',
        description: 'Spicy and sour prawn soup with lemongrass, galangal, and kaffir lime leaves',
        price: 12.50,
        category: 'Starters and Salads',
        imageUrl: 'https://images.unsplash.com/photo-1548943487-a2e4e43b4853',
      ),
      MenuItem(
        name: 'Som Tum',
        description: 'Green papaya salad with peanuts, tomatoes, and spicy lime dressing',
        price: 9.75,
        category: 'Starters and Salads',
        imageUrl: 'https://images.unsplash.com/photo-1626509653291-8a0d173f9fdd',
      ),
      MenuItem(
        name: 'Larb Gai',
        description: 'Spicy minced chicken salad with mint, lime, and roasted rice powder',
        price: 10.95,
        category: 'Starters and Salads',
        imageUrl: 'https://images.unsplash.com/photo-1580212206172-dbea2d1b64df',
      ),
      
      // Rice dishes
      MenuItem(
        name: 'Khao Pad',
        description: 'Traditional Thai fried rice with vegetables, egg, and your choice of protein',
        price: 14.50,
        category: 'Rice',
        imageUrl: 'https://images.unsplash.com/photo-1604908177453-7462950a6a3b',
      ),
      MenuItem(
        name: 'Pad Krapow',
        description: 'Stir-fried basil with minced pork and steamed rice topped with fried egg',
        price: 15.25,
        category: 'Rice',
        imageUrl: 'https://images.unsplash.com/photo-1569562211083-9cac90716cce',
      ),
      MenuItem(
        name: 'Green Curry',
        description: 'Rich green curry with bamboo shoots, eggplant, and Thai basil served with jasmine rice',
        price: 16.95,
        category: 'Rice',
        imageUrl: 'https://images.unsplash.com/photo-1455619452474-d2be8b1e70cd',
      ),
      
      // Drinks
      MenuItem(
        name: 'Thai Iced Tea',
        description: 'Sweet tea with condensed milk and a hint of star anise',
        price: 5.50,
        category: 'Drinks',
        imageUrl: 'https://images.unsplash.com/photo-1616192362991-f27ac09b82ec',
      ),
      MenuItem(
        name: 'Coconut Smoothie',
        description: 'Fresh coconut blended with ice and a touch of palm sugar',
        price: 6.75,
        category: 'Drinks',
        imageUrl: 'https://images.unsplash.com/photo-1546549095-5d8bc3c37fdd',
      ),
      MenuItem(
        name: 'Lemongrass Soda',
        description: 'Refreshing soda infused with fragrant lemongrass and lime',
        price: 4.95,
        category: 'Drinks',
        imageUrl: 'https://images.unsplash.com/photo-1556679343-c1c3d05a3ad5',
      ),
    ];
    
    // Animation pour les cartes de menu
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Méthode pour ajouter un plat aléatoire
  void _addRandomItem() {
    final categoryIndex = random.nextInt(categories.length);
    final category = categories[categoryIndex];
    
    final List<String> thaiDishes = [
      'Pineapple Fried Rice',
      'Massaman Curry',
      'Tom Kha Gai',
      'Pad See Ew',
      'Pla Rad Prik',
      'Guay Teow',
      'Mango Sticky Rice',
      'Thai Milk Tea',
      'Lime Mojito',
      'Lychee Lemonade'
    ];
    
    final List<String> descriptions = [
      'A delicious Thai specialty with authentic flavors and fresh ingredients',
      'Traditional recipe passed down through generations of Thai chefs',
      'Popular street food dish with a modern twist',
      'Healthy and flavorful option with aromatic herbs',
      'Chef\'s special with secret spice blend',
    ];
    
    final newItem = MenuItem(
      name: thaiDishes[random.nextInt(thaiDishes.length)],
      description: descriptions[random.nextInt(descriptions.length)],
      price: (random.nextInt(200) + 75) / 10, // Prix entre 7.5 et 27.5
      category: category,
      imageUrl: 'https://images.unsplash.com/photo-${1550000000 + random.nextInt(100000000)}',
    );
    
    setState(() {
      menuItems.add(newItem);
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added new dish: ${newItem.name} to ${newItem.category}'),
        backgroundColor: Colors.amber.shade700,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Utilisation de MediaQuery pour obtenir les dimensions de l'écran
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 360;
    final isMediumScreen = screenSize.width >= 360 && screenSize.width < 600;
    final isLargeScreen = screenSize.width >= 600;
    
    // Ajustement des tailles en fonction de l'écran
    final titleFontSize = isSmallScreen ? 30.0 : (isMediumScreen ? 38.0 : 45.0);
    final menuTitleFontSize = isSmallScreen ? 32.0 : (isMediumScreen ? 40.0 : 48.0);
    final categoryFontSize = isSmallScreen ? 18.0 : (isMediumScreen ? 22.0 : 26.0);
    final categoryIconSize = isSmallScreen ? 22.0 : (isMediumScreen ? 28.0 : 32.0);
    final cardWidth = isSmallScreen ? screenSize.width * 0.85 : (isMediumScreen ? 280.0 : 320.0);
    final cardHeight = isSmallScreen ? 200.0 : (isMediumScreen ? 220.0 : 250.0);
    final decorativeImageSize = isSmallScreen ? 180.0 : (isMediumScreen ? 230.0 : 280.0);
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Thai Cuisine',
          style: GoogleFonts.dancingScript(
            fontSize: titleFontSize,
            fontWeight: FontWeight.bold,
            color: Colors.amber.shade300,
          ),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black87,
              Colors.brown.shade900,
              Colors.black87,
            ],
          ),
        ),
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 20.0, top: 10.0, bottom: 20.0),
                    child: Text(
                      'Menu',
                      style: GoogleFonts.dancingScript(
                        fontSize: menuTitleFontSize,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade200,
                      ),
                    ),
                  ),
                  
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return ListView.builder(
                          itemCount: categories.length,
                          itemBuilder: (context, index) {
                            final category = categories[index];
                            final categoryItems = menuItems
                                .where((item) => item.category == category)
                                .toList();
                            
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _getCategoryIcon(category),
                                        color: Colors.amber.shade300,
                                        size: categoryIconSize,
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          category,
                                          style: GoogleFonts.poppins(
                                            fontSize: categoryFontSize,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.amber.shade100,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                
                                SizedBox(
                                  height: cardHeight,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isSmallScreen ? 10.0 : 15.0,
                                    ),
                                    itemCount: categoryItems.length,
                                    itemBuilder: (context, itemIndex) {
                                      final item = categoryItems[itemIndex];
                                      return FadeTransition(
                                        opacity: _animation,
                                        child: SlideTransition(
                                          position: Tween<Offset>(
                                            begin: const Offset(0.5, 0),
                                            end: Offset.zero,
                                          ).animate(_animation),
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isSmallScreen ? 3.0 : 5.0,
                                            ),
                                            child: MenuItemCard(
                                              menuItem: item,
                                              width: cardWidth,
                                              isSmallScreen: isSmallScreen,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                
                                const SizedBox(height: 15),
                                
                                if (index < categories.length - 1)
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isSmallScreen ? 20.0 : 40.0,
                                    ),
                                    child: Divider(
                                      color: Colors.amber.shade900.withOpacity(0.3),
                                      thickness: 1,
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            
            // Image décorative avec découpe artistique en bas à droite
            // Ajustée selon la taille de l'écran
            if (!isSmallScreen || (isSmallScreen && screenSize.height > 600))
              Positioned(
                bottom: -40,
                right: -40,
                child: Opacity(
                  opacity: 0.5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: Image.network(
                      'https://images.unsplash.com/photo-1562565652-a0d8f0c59eb4',
                      width: decorativeImageSize,
                      height: decorativeImageSize,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: decorativeImageSize,
                          height: decorativeImageSize,
                          decoration: BoxDecoration(
                            color: Colors.amber.shade900.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(100),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addRandomItem,
        backgroundColor: Colors.amber.shade700,
        child: const Icon(Icons.add, color: Colors.black87),
        tooltip: 'Add a random dish',
      ),
    );
  }
  
  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Starters and Salads':
        return Icons.fastfood;
      case 'Rice':
        return Icons.rice_bowl;
      case 'Drinks':
        return Icons.local_drink;
      default:
        return Icons.restaurant;
    }
  }
}

class MenuItemCard extends StatelessWidget {
  final MenuItem menuItem;
  final double width;
  final bool isSmallScreen;
  
  const MenuItemCard({
    Key? key, 
    required this.menuItem,
    this.width = 280.0,
    this.isSmallScreen = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Ajuster les tailles en fonction de la taille de l'écran
    final titleFontSize = isSmallScreen ? 14.0 : 16.0;
    final descriptionFontSize = isSmallScreen ? 10.0 : 12.0;
    final priceFontSize = isSmallScreen ? 14.0 : 16.0;
    final imageHeight = isSmallScreen ? 100.0 : 120.0;
    final paddingSize = isSmallScreen ? 8.0 : 12.0;
    
    return Container(
      width: width,
      margin: EdgeInsets.symmetric(vertical: isSmallScreen ? 5.0 : 10.0),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: Colors.amber.shade900.withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image du plat avec gestion des erreurs
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(15),
              topRight: Radius.circular(15),
            ),
            child: Image.network(
              menuItem.imageUrl,
              height: imageHeight,
              width: double.infinity,
              fit: BoxFit.cover,
              // Gestion des erreurs d'image
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: imageHeight,
                  color: Colors.amber.shade900.withOpacity(0.2),
                  child: Center(
                    child: Icon(
                      Icons.restaurant,
                      size: isSmallScreen ? 40 : 50,
                      color: Colors.amber,
                    ),
                  ),
                );
              },
              // Utilisation d'un placeholder pendant le chargement
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  height: imageHeight,
                  color: Colors.black38,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: Colors.amber.shade300,
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded / 
                              loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  ),
                );
              },
            ),
          ),
          
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(paddingSize),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom du plat
                  Text(
                    menuItem.name,
                    style: GoogleFonts.poppins(
                      fontSize: titleFontSize,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  SizedBox(height: isSmallScreen ? 2 : 4),
                  
                  // Description du plat
                  Expanded(
                    child: Text(
                      menuItem.description,
                      style: GoogleFonts.poppins(
                        fontSize: descriptionFontSize,
                        color: Colors.grey.shade300,
                      ),
                      maxLines: isSmallScreen ? 2 : 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  
                  SizedBox(height: isSmallScreen ? 4 : 8),
                  
                  // Prix
                  Text(
                    '\$${menuItem.price.toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(
                      fontSize: priceFontSize,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade300,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
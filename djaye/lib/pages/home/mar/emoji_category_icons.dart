import 'package:flutter/material.dart';
import 'dart:ui';


class GlassmorphicEmojiIcon extends StatelessWidget {
  final String emoji;
  final String label;
  final List<Color> colors;
  final double size;
  final VoidCallback? onTap;
  final bool isSelected;

  const GlassmorphicEmojiIcon({
    Key? key,
    required this.emoji,
    required this.label,
    required this.colors,
    this.size = 70.0,
    this.onTap,
    this.isSelected = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final adjustedSize = size * 0.95;
    
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: adjustedSize + 20, 
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: adjustedSize,
              height: adjustedSize,
              child: Stack(
                children: [
                  
                  ClipRRect(
                    borderRadius: BorderRadius.circular(adjustedSize * 0.25),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(adjustedSize * 0.25),
                          color: Colors.white.withOpacity(0.1),
                          border: Border.all(
                            color: isSelected 
                              ? Colors.white.withOpacity(0.5) 
                              : Colors.white.withOpacity(0.2),
                            width: isSelected ? 2.0 : 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.all(adjustedSize * 0.1),
                      child: CustomPaint(
                        painter: GradientShapesPainter(colors),
                      ),
                    ),
                  ),
                  
                  Center(
                    child: Text(
                      emoji,
                      style: TextStyle(
                        fontSize: adjustedSize * 0.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 4), 
          Container(
            width: adjustedSize,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10, 
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class EmojiCategoryExample extends StatefulWidget {
  const EmojiCategoryExample({Key? key}) : super(key: key);

  @override
  State<EmojiCategoryExample> createState() => _EmojiCategoryExampleState();
}

class _EmojiCategoryExampleState extends State<EmojiCategoryExample> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> categories = [
      {
        'name': 'Restaurants',
        'emoji': '🍽️',
        'colors': [Color(0xFFFF5E7A), Color(0xFFFF9945)],
      },
      {
        'name': 'Bars',
        'emoji': '🍻',
        'colors': [Color(0xFF36D1DC), Color(0xFF5B86E5)],
      },
      {
        'name': 'Plages',
        'emoji': '🏖️',
        'colors': [Color(0xFF00C9FF), Color(0xFF92FE9D)],
      },
      {
        'name': 'Musées',
        'emoji': '🏛️',
        'colors': [Color(0xFFB721FF), Color(0xFF21D4FD)],
      },
      {
        'name': 'Parcs',
        'emoji': '🌳',
        'colors': [Color(0xFF56AB2F), Color(0xFFA8E063)],
      },
      {
        'name': 'Hôtels',
        'emoji': '🏨',
        'colors': [Color(0xFFFF8008), Color(0xFFFFC837)],
      },
      {
        'name': 'Sports',
        'emoji': '⚽',
        'colors': [Color(0xFFBC4E9C), Color(0xFFF80759)],
      },
      {
        'name': 'Shopping',
        'emoji': '🛍️',
        'colors': [Color(0xFF396AFC), Color(0xFF2948FF)],
      },
    ];

    return Scaffold(
      backgroundColor: Color(0xFF1A1625), 
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Catégories avec Emojis',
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
                    final category = categories[index];
                    final isSelected = category['name'] == _selectedCategory;
                    
                    return GlassmorphicEmojiIcon(
                      emoji: category['emoji'],
                      label: category['name'],
                      colors: category['colors'],
                      isSelected: isSelected,
                      size: 70,
                      onTap: () {
                        
                        setState(() {
                          if (_selectedCategory == category['name']) {
                            _selectedCategory = null;
                          } else {
                            _selectedCategory = category['name'];
                          }
                        });
                        
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Catégorie ${category['name']} ${isSelected ? 'désélectionnée' : 'sélectionnée'}'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              
              SizedBox(height: 20),
              
              
              Text(
                'Version Scrollable',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 10),
              
              Container(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected = category['name'] == _selectedCategory;
                    
                    return Container(
                      margin: EdgeInsets.only(right: 20),
                      width: 65, 
                      child: GlassmorphicEmojiIcon(
                        emoji: category['emoji'],
                        label: category['name'],
                        colors: category['colors'],
                        isSelected: isSelected,
                        size: 70,
                        onTap: () {
                          
                          setState(() {
                            if (_selectedCategory == category['name']) {
                              _selectedCategory = null;
                            } else {
                              _selectedCategory = category['name'];
                            }
                          });
                          
                          
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Catégorie ${category['name']} ${isSelected ? 'désélectionnée' : 'sélectionnée'}'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class GradientShapesPainter extends CustomPainter {
  final List<Color> colors;
  
  GradientShapesPainter(this.colors);
  
  @override
  void paint(Canvas canvas, Size size) {
    
    
    final Paint circlePaint = Paint()
      ..shader = RadialGradient(
        colors: [colors[0], colors[0].withOpacity(0)],
        radius: 0.5,
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.3, size.height * 0.3),
        radius: size.width * 0.5,
      ));
    
    canvas.drawCircle(
      Offset(size.width * 0.3, size.height * 0.3),
      size.width * 0.5,
      circlePaint,
    );
    
    
    if (colors.length > 1) {
      final Paint shapePaint = Paint()
        ..shader = LinearGradient(
          colors: [colors[1], colors[1].withOpacity(0)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      
      final path = Path()
        ..moveTo(size.width * 0.7, size.height * 0.2)
        ..quadraticBezierTo(
          size.width, size.height * 0.3,
          size.width * 0.8, size.height * 0.8,
        )
        ..quadraticBezierTo(
          size.width * 0.7, size.height,
          size.width * 0.5, size.height * 0.7,
        )
        ..close();
      
      canvas.drawPath(path, shapePaint);
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

import 'package:flutter/material.dart';
import 'dart:ui';

class GlassmorphicIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color primaryColor;
  final Color secondaryColor;
  final double size;
  final VoidCallback? onTap;
  final bool withBlur;

  const GlassmorphicIcon({
    Key? key,
    required this.icon,
    required this.label,
    required this.primaryColor,
    required this.secondaryColor,
    this.size = 70.0,
    this.onTap,
    this.withBlur = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min, // Pour minimiser l'espace vertical
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.25),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.2),
                  blurRadius: 15,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Stack(
              children: [
                // Gradient background with blur
                ClipRRect(
                  borderRadius: BorderRadius.circular(size * 0.25),
                  child: BackdropFilter(
                    filter: withBlur
                        ? ImageFilter.blur(sigmaX: 5, sigmaY: 5)
                        : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(size * 0.25),
                        color: Colors.white.withOpacity(0.1),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            primaryColor.withOpacity(0.6),
                            secondaryColor.withOpacity(0.2),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Decorative elements
                Positioned(
                  right: -size * 0.15,
                  top: -size * 0.15,
                  child: Container(
                    width: size * 0.4,
                    height: size * 0.4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: secondaryColor.withOpacity(0.6),
                    ),
                  ),
                ),
                
                Positioned(
                  left: -size * 0.1,
                  bottom: -size * 0.1,
                  child: Container(
                    width: size * 0.3,
                    height: size * 0.3,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primaryColor.withOpacity(0.5),
                    ),
                  ),
                ),
                
                // Icon
                Center(
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: size * 0.45,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 4), // Réduit l'espace entre l'icône et le texte
        Container(
          width: size, // Limiter la largeur du texte à celle de l'icône
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 11, // Réduire légèrement la taille de la police
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1, // Limiter à une seule ligne
            overflow: TextOverflow.ellipsis, // Ajouter des points de suspension si nécessaire
          ),
        ),
      ],
    );
  }
}

// Pour un design encore plus proche des images de référence
class GlassmorphicIconV2 extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<Color> colors;
  final double size;
  final VoidCallback? onTap;

  const GlassmorphicIconV2({
    Key? key,
    required this.icon,
    required this.label,
    required this.colors,
    this.size = 70.0,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Calculer une taille ajustée pour éviter le dépassement
    final adjustedSize = size * 0.95; // Réduire légèrement la taille
    
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: adjustedSize + 20, // Hauteur totale maximale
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
                  // Main container with glass effect
                  ClipRRect(
                    borderRadius: BorderRadius.circular(adjustedSize * 0.25),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(adjustedSize * 0.25),
                          color: Colors.white.withOpacity(0.1),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  // Colored gradient shapes behind the glass
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.all(adjustedSize * 0.1),
                      child: CustomPaint(
                        painter: GradientShapesPainter(colors),
                      ),
                    ),
                  ),
                  
                  // Icon on top
                  Center(
                    child: Icon(
                      icon,
                      color: Colors.white,
                      size: adjustedSize * 0.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 4), // Espace réduit
          Container(
            width: adjustedSize,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10, // Taille de police réduite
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

class GradientShapesPainter extends CustomPainter {
  final List<Color> colors;
  
  GradientShapesPainter(this.colors);
  
  @override
  void paint(Canvas canvas, Size size) {
    // Add custom shapes with gradients here
    // Example: a circular gradient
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
    
    // Another shape with different gradient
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

// Extension pour faciliter la génération de couleurs
extension ColorUtil on Color {
  Color getShade(double factor) {
    assert(factor >= 0 && factor <= 1);
    
    int r = (this.red + ((255 - this.red) * factor)).round();
    int g = (this.green + ((255 - this.green) * factor)).round();
    int b = (this.blue + ((255 - this.blue) * factor)).round();
    
    return Color.fromARGB(this.alpha, r, g, b);
  }
}
// widgets/djaye_background.dart
import 'package:flutter/material.dart';
import 'dart:math' as math;

// Widget d'arrière-plan avec formes fluides animées
class DjayeBackground extends StatefulWidget {
  final Widget child;    // Contenu à afficher par-dessus l'arrière-plan
  final bool animate;    // Activer/désactiver l'animation
  
  const DjayeBackground({
    Key? key,
    required this.child,
    this.animate = true,
  }) : super(key: key);

  @override
  State<DjayeBackground> createState() => _DjayeBackgroundState();
}

class _DjayeBackgroundState extends State<DjayeBackground> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  
  @override
  void initState() {
    super.initState();
    
    if (widget.animate) {
      // Animation continue pour les formes fluides
      _animationController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 30),
      )..repeat();
    } else {
      // Position fixe si l'animation est désactivée
      _animationController = AnimationController(
        vsync: this,
        value: 0.5,
      );
    }
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Formes d'arrière-plan
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, _) {
            return CustomPaint(
              size: Size.infinite,
              painter: BackgroundShapesPainter(_animationController.value),
            );
          },
        ),
        
        // Contenu principal
        widget.child,
      ],
    );
  }
}

// Peintre personnalisé pour dessiner les formes fluides
class BackgroundShapesPainter extends CustomPainter {
  final double animationValue;
  
  BackgroundShapesPainter(this.animationValue);
  
  @override
  void paint(Canvas canvas, Size size) {
    // Fond noir de base
    final Paint backgroundPaint = Paint()..color = Colors.black;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), backgroundPaint);
    
    // Dessiner les formes animées
    _drawShape(
      canvas, 
      size, 
      const Color(0xFFFF00FF).withOpacity(0.3), // Rose
      0.2, 
      0.3, 
      size.width * 0.6,
      size.height * 0.4,
      animationValue,
    );
    
    _drawShape(
      canvas, 
      size, 
      const Color(0xFF00BFFF).withOpacity(0.2), // Bleu
      0.7, 
      0.2, 
      size.width * 0.5,
      size.height * 0.5,
      animationValue + 0.3,
    );
    
    _drawShape(
      canvas, 
      size, 
      const Color(0xFFFF355E).withOpacity(0.25), // Rouge
      0.5, 
      0.7, 
      size.width * 0.7,
      size.height * 0.3,
      animationValue + 0.6,
    );
    
    _drawShape(
      canvas, 
      size, 
      const Color(0xFF6A0DAD).withOpacity(0.2), // Violet
      0.1, 
      0.8, 
      size.width * 0.5,
      size.height * 0.5,
      animationValue + 0.9,
    );
  }
  
  // Fonction pour dessiner une forme fluide animée
  void _drawShape(
    Canvas canvas, 
    Size size, 
    Color color, 
    double startX, 
    double startY, 
    double width, 
    double height,
    double animOffset,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    
    // Calcul de la position animée
    final x = (size.width * startX) + (size.width * 0.1 * math.sin(animOffset * 2 * math.pi));
    final y = (size.height * startY) + (size.height * 0.1 * math.cos(animOffset * 2 * math.pi));
    
    // Création du chemin pour la forme
    final path = Path();
    path.moveTo(x, y);
    
    // Génération d'une forme aléatoire avec des courbes de bézier
    final totalPoints = 6;
    final angleStep = 2 * math.pi / totalPoints;
    
    for (int i = 0; i < totalPoints; i++) {
      final angle = i * angleStep;
      final nextAngle = (i + 1) * angleStep;
      
      // Rayon du point courant avec variation
      final radius = width * (0.3 + 0.1 * math.sin(animOffset * 2 * math.pi + i));
      
      // Calcul du point courant
      final currentX = x + radius * math.cos(angle);
      final currentY = y + radius * math.sin(angle);
      
      // Point suivant avec variation
      final nextRadius = width * (0.3 + 0.1 * math.sin(animOffset * 2 * math.pi + i + 1));
      final nextX = x + nextRadius * math.cos(nextAngle);
      final nextY = y + nextRadius * math.sin(nextAngle);
      
      // Point de contrôle - entre les deux points mais tiré vers l'extérieur
      final controlAngle = angle + angleStep / 2;
      final controlRadius = width * (0.4 + 0.15 * math.sin(animOffset * 2 * math.pi + i + 0.5));
      
      final controlX = x + controlRadius * math.cos(controlAngle);
      final controlY = y + controlRadius * math.sin(controlAngle);
      
      path.quadraticBezierTo(controlX, controlY, nextX, nextY);
    }
    
    path.close();
    canvas.drawPath(path, paint);
  }
  
  @override
  bool shouldRepaint(BackgroundShapesPainter oldDelegate) => true;
}
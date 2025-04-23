import 'dart:ui';
import 'package:flutter/material.dart';

/// Widget qui crée une icône glassmorphic avec une forme personnalisée basée sur l'emoji
class EmojiShapedGlassIcon extends StatelessWidget {
  final String emoji;
  final String label;
  final List<Color> colors;
  final double size;
  final VoidCallback? onTap;
  final bool isSelected;

  const EmojiShapedGlassIcon({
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
    // Calculer une taille ajustée pour éviter le dépassement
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
                  // Custom shaped container based on emoji type
                  CustomShapedContainer(
                    emoji: emoji,
                    colors: colors,
                    size: adjustedSize,
                    isSelected: isSelected,
                  ),
                  
                  // Emoji on top
                  Center(
                    child: Text(
                      emoji,
                      style: TextStyle(
                        fontSize: adjustedSize * 0.4,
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
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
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

class CustomShapedContainer extends StatelessWidget {
  final String emoji;
  final List<Color> colors;
  final double size;
  final bool isSelected;

  const CustomShapedContainer({
    Key? key,
    required this.emoji,
    required this.colors,
    required this.size,
    required this.isSelected,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Déterminer la forme en fonction de l'emoji
    final ShapeType shapeType = _getShapeType();
    
    return Stack(
      children: [
        // Effet de flou glassmorphique
        ClipPath(
          clipper: CustomShapeClipper(shapeType),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
              ),
            ),
          ),
        ),
        
        // Forme avec dégradé
        Container(
          width: size,
          height: size,
          child: CustomPaint(
            painter: CustomShapePainter(
              shapeType: shapeType,
              colors: colors,
              isSelected: isSelected,
            ),
          ),
        ),
      ],
    );
  }
  
  // Déterminer le type de forme basé sur l'emoji
  ShapeType _getShapeType() {
    switch (emoji) {
      case '🍽️':
      case '🍲':
      case '🍴':
        return ShapeType.plate;
      case '🍻':
      case '🍺':
      case '🍹':
        return ShapeType.glass;
      case '🏖️':
      case '⛱️':
        return ShapeType.beach;
      case '🏛️':
      case '🏢':
      case '🏫':
        return ShapeType.building;
      case '🏨':
        return ShapeType.hotel;
      case '🌳':
      case '🌲':
      case '🌴':
        return ShapeType.nature;
      case '⚽':
      case '🏀':
      case '🎾':
        return ShapeType.ball;
      case '🛍️':
      case '🛒':
        return ShapeType.bag;
      case '🎬':
      case '🎦':
        return ShapeType.cinema;
      case '🎵':
      case '🎸':
      case '🎹':
        return ShapeType.music;
      case '💆':
      case '💇':
        return ShapeType.spa;
      case '🎪':
      case '🎭':
        return ShapeType.event;
      case '❤️':
      case '♥️':
      case '💖':
        return ShapeType.heart;
      case '📝':
      case '📄':
      case '📋':
        return ShapeType.document;
      case '🎧':
      case '🎤':
        return ShapeType.audio;
      default:
        return ShapeType.rounded;
    }
  }
}

// Énumération des différentes formes disponibles
enum ShapeType {
  rounded, // forme par défaut (carré arrondi)
  heart,   // forme de cœur pour les favoris
  document, // forme de document pour les commentaires
  plate,   // forme d'assiette pour restaurants
  glass,   // forme de verre pour bars
  beach,   // forme de plage
  building, // forme de bâtiment pour musées
  nature,  // forme d'arbre pour parcs
  hotel,   // forme d'hôtel
  ball,    // forme de ballon pour sports
  bag,     // forme de sac pour shopping
  cinema,  // forme de caméra pour cinéma
  music,   // forme de note de musique
  spa,     // forme pour spa
  event,   // forme pour événements
  audio,   // forme pour audio
}

class CustomShapeClipper extends CustomClipper<Path> {
  final ShapeType shapeType;
  
  CustomShapeClipper(this.shapeType);
  
  @override
  Path getClip(Size size) {
    return _getPath(size, shapeType);
  }
  
  @override
  bool shouldReclip(CustomShapeClipper oldClipper) {
    return oldClipper.shapeType != shapeType;
  }
}

class CustomShapePainter extends CustomPainter {
  final ShapeType shapeType;
  final List<Color> colors;
  final bool isSelected;
  
  CustomShapePainter({
    required this.shapeType,
    required this.colors,
    required this.isSelected,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final path = _getPath(size, shapeType);
    
    // Créer un dégradé basé sur les couleurs
    final Paint paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    
    // Dessiner la forme avec le dégradé
    canvas.drawPath(path, paint);
    
    // Ajouter une bordure si sélectionné
    if (isSelected) {
      final Paint borderPaint = Paint()
        ..color = Colors.white.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      
      canvas.drawPath(path, borderPaint);
      
      // Ajouter un glow si sélectionné
      final Paint glowPaint = Paint()
        ..color = colors[0].withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4.0);
      
      canvas.drawPath(path, glowPaint);
    }
  }
  
  @override
  bool shouldRepaint(CustomShapePainter oldDelegate) {
    return oldDelegate.shapeType != shapeType || 
           oldDelegate.isSelected != isSelected ||
           oldDelegate.colors != colors;
  }
}

// Fonction pour générer le Path selon le type de forme
Path _getPath(Size size, ShapeType shapeType) {
  final Path path = Path();
  
  switch (shapeType) {
    case ShapeType.rounded:
      // Carré arrondi standard
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(size.width * 0.25),
      );
      path.addRRect(rect);
      break;
    
    case ShapeType.heart:
      // Forme de cœur
      final double width = size.width;
      final double height = size.height;
      
      path.moveTo(width / 2, height * 0.25);
      path.cubicTo(
        width * 0.2, height * 0.05,
        width * 0.05, height * 0.4,
        width / 2, height * 0.8
      );
      path.cubicTo(
        width * 0.95, height * 0.4,
        width * 0.8, height * 0.05,
        width / 2, height * 0.25
      );
      break;
    
    case ShapeType.document:
      // Forme de document/commentaire
      final double width = size.width;
      final double height = size.height;
      final cornerRadius = width * 0.15;
      
      path.moveTo(cornerRadius, 0);
      path.lineTo(width - cornerRadius, 0);
      path.quadraticBezierTo(width, 0, width, cornerRadius);
      path.lineTo(width, height - cornerRadius - (height * 0.15));
      path.quadraticBezierTo(width, height - (height * 0.15), width - cornerRadius, height - (height * 0.15));
      path.lineTo(width * 0.6, height - (height * 0.15));
      path.lineTo(width * 0.5, height);
      path.lineTo(width * 0.4, height - (height * 0.15));
      path.lineTo(cornerRadius, height - (height * 0.15));
      path.quadraticBezierTo(0, height - (height * 0.15), 0, height - cornerRadius - (height * 0.15));
      path.lineTo(0, cornerRadius);
      path.quadraticBezierTo(0, 0, cornerRadius, 0);
      break;
      
    case ShapeType.plate:
      // Forme d'assiette pour restaurants
      final double centerX = size.width / 2;
      final double centerY = size.height / 2;
      final double radius = size.width * 0.45;
      
      // Assiette circulaire avec bord
      path.addOval(Rect.fromCircle(center: Offset(centerX, centerY), radius: radius));
      break;
      
    case ShapeType.glass:
      // Forme de verre pour bars
      final double width = size.width;
      final double height = size.height;
      
      path.moveTo(width * 0.3, 0);
      path.lineTo(width * 0.7, 0);
      path.lineTo(width * 0.6, height * 0.7);
      path.lineTo(width * 0.4, height * 0.7);
      path.close();
      
      // Ajouter la base du verre
      path.moveTo(width * 0.35, height * 0.7);
      path.lineTo(width * 0.35, height * 0.8);
      path.lineTo(width * 0.65, height * 0.8);
      path.lineTo(width * 0.65, height * 0.7);
      break;
      
    case ShapeType.beach:
      // Forme de parasol de plage
      final double centerX = size.width / 2;
      final double centerY = size.height / 2;
      
      // Dessiner le parasol
      path.moveTo(centerX, size.height);
      path.lineTo(centerX, centerY);
      
      // Courbe pour le parasol
      path.moveTo(size.width * 0.1, centerY * 1.2);
      path.quadraticBezierTo(centerX, centerY * 0.7, size.width * 0.9, centerY * 1.2);
      path.close();
      break;
      
    case ShapeType.building:
      // Forme de bâtiment pour musées
      final double width = size.width;
      final double height = size.height;
      
      // Base du bâtiment
      path.moveTo(width * 0.1, height * 0.3);
      path.lineTo(width * 0.1, height);
      path.lineTo(width * 0.9, height);
      path.lineTo(width * 0.9, height * 0.3);
      
      // Toit
      path.lineTo(width * 0.5, height * 0.1);
      path.close();
      
      // Pilliers (colonnes)
      final double columnWidth = width * 0.1;
      final double columnSpace = width * 0.15;
      for (int i = 0; i < 5; i++) {
        final double x = width * 0.1 + columnSpace * i;
        path.addRect(Rect.fromLTWH(x, height * 0.3, columnWidth, height * 0.6));
      }
      break;
      
    case ShapeType.nature:
      // Forme d'arbre pour parcs
      final double width = size.width;
      final double height = size.height;
      
      // Tronc
      path.addRect(Rect.fromLTWH(width * 0.4, height * 0.6, width * 0.2, height * 0.4));
      
      // Feuillage
      path.addOval(Rect.fromLTWH(width * 0.1, height * 0.1, width * 0.8, width * 0.8));
      break;
      
    case ShapeType.hotel:
      // Forme d'hôtel
      final double width = size.width;
      final double height = size.height;
      
      // Bâtiment principal
      path.addRect(Rect.fromLTWH(width * 0.2, height * 0.2, width * 0.6, height * 0.8));
      
      // Toit
      path.moveTo(width * 0.1, height * 0.2);
      path.lineTo(width * 0.5, height * 0.05);
      path.lineTo(width * 0.9, height * 0.2);
      path.close();
      break;
      
    case ShapeType.ball:
      // Forme de ballon pour sports
      final double centerX = size.width / 2;
      final double centerY = size.height / 2;
      final double radius = size.width * 0.45;
      
      path.addOval(Rect.fromCircle(center: Offset(centerX, centerY), radius: radius));
      
      // Ajouter quelques lignes pour suggérer un ballon
      path.moveTo(centerX - radius, centerY);
      path.lineTo(centerX + radius, centerY);
      path.moveTo(centerX, centerY - radius);
      path.lineTo(centerX, centerY + radius);
      break;
      
    case ShapeType.bag:
      // Forme de sac pour shopping
      final double width = size.width;
      final double height = size.height;
      
      // Corps du sac
      path.moveTo(width * 0.1, height * 0.3);
      path.lineTo(width * 0.1, height * 0.9);
      path.quadraticBezierTo(width * 0.1, height, width * 0.2, height);
      path.lineTo(width * 0.8, height);
      path.quadraticBezierTo(width * 0.9, height, width * 0.9, height * 0.9);
      path.lineTo(width * 0.9, height * 0.3);
      path.close();
      
      // Anses du sac
      path.moveTo(width * 0.25, height * 0.3);
      path.quadraticBezierTo(width * 0.25, height * 0.1, width * 0.4, height * 0.1);
      path.lineTo(width * 0.4, height * 0.3);
      
      path.moveTo(width * 0.75, height * 0.3);
      path.quadraticBezierTo(width * 0.75, height * 0.1, width * 0.6, height * 0.1);
      path.lineTo(width * 0.6, height * 0.3);
      break;
      
    case ShapeType.cinema:
      // Forme de clap de cinéma
      final double width = size.width;
      final double height = size.height;
      
      // Corps principal
      path.addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, height * 0.2, width, height * 0.8),
        Radius.circular(width * 0.05),
      ));
      
      // Partie supérieure (clap)
      path.moveTo(0, height * 0.2);
      path.lineTo(width, height * 0.1);
      path.lineTo(width, height * 0.3);
      path.lineTo(0, height * 0.4);
      path.close();
      break;
      
    case ShapeType.music:
      // Forme de note de musique
      final double width = size.width;
      final double height = size.height;
      
      // Corps de la note
      path.addOval(Rect.fromLTWH(width * 0.1, height * 0.5, width * 0.4, width * 0.3));
      
      // Queue de la note
      path.moveTo(width * 0.5, height * 0.5);
      path.lineTo(width * 0.5, height * 0.15);
      path.lineTo(width * 0.85, height * 0.05);
      path.lineTo(width * 0.85, height * 0.4);
      path.close();
      break;
      
    case ShapeType.spa:
      // Forme pour spa (goutte d'eau stylisée)
      final double centerX = size.width / 2;
      final double centerY = size.height / 2;
      
      path.moveTo(centerX, size.height * 0.1);
      path.quadraticBezierTo(
        size.width * 0.1, size.height * 0.5,
        centerX, size.height * 0.9
      );
      path.quadraticBezierTo(
        size.width * 0.9, size.height * 0.5,
        centerX, size.height * 0.1
      );
      break;
      
    case ShapeType.event:
      // Forme pour événements (ticket)
      final double width = size.width;
      final double height = size.height;
      
      // Corps du ticket
      path.addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, width, height),
        Radius.circular(width * 0.1),
      ));
      
      // Ligne perforée
      for (double i = height * 0.1; i < height; i += height * 0.1) {
        path.addOval(Rect.fromCircle(
          center: Offset(width * 0.05, i),
          radius: width * 0.01,
        ));
        path.addOval(Rect.fromCircle(
          center: Offset(width * 0.95, i),
          radius: width * 0.01,
        ));
      }
      break;
      
    case ShapeType.audio:
      // Forme d'écouteur/casque audio
      final double width = size.width;
      final double height = size.height;
      
      // Bandeau
      path.addOval(Rect.fromLTWH(width * 0.2, 0, width * 0.6, height * 0.5));
      
      // Écouteurs
      path.addOval(Rect.fromLTWH(width * 0.05, height * 0.4, width * 0.3, width * 0.3));
      path.addOval(Rect.fromLTWH(width * 0.65, height * 0.4, width * 0.3, width * 0.3));
      break;
  }
  
  return path;
}
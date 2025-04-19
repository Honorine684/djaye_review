// widgets/glass_container.dart
import 'package:djaye/payement/modelDeDonne.dart';
import 'package:flutter/material.dart';
import 'dart:ui';
// widgets/neon_button.dart
import 'package:flutter/material.dart';
import 'package:flutter/material.dart';


// Conteneur avec effet verre (glassmorphism)
class GlassContainer extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final EdgeInsets padding;
  final BorderRadius borderRadius;
  
  const GlassContainer({
    Key? key,
    required this.child,
    this.blur = 10,
    this.opacity = 0.1,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(opacity),
            borderRadius: borderRadius,
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1.5,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}


// Bouton avec effet néon animé
class NeonButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isLoading;
  
  const NeonButton({
    Key? key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
  }) : super(key: key);
  
  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  
  @override
  void initState() {
    super.initState();
    // Animation de pulsation pour l'effet néon
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    
    _animation = Tween<double>(begin: 1.0, end: 1.5).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          height: 55,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF3E9D).withOpacity(0.5 * _animation.value * 0.5),
                blurRadius: 10 * _animation.value,
                spreadRadius: -2,
              ),
              BoxShadow(
                color: const Color(0xFF0E8DF7).withOpacity(0.5 * _animation.value * 0.5),
                blurRadius: 10 * _animation.value,
                spreadRadius: -2,
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: widget.isLoading ? null : widget.onPressed,
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 0,
            ).copyWith(
              overlayColor: MaterialStateProperty.all(
                Colors.white.withOpacity(0.1),
              ),
            ),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFF3E9D),
                    Color(0xFF0E8DF7),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: Center(
                child: widget.isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      widget.text,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
              ),
            ),
          ),
        );
      }
    );
  }
}

// widgets/itinerary_item.dart


// Item individuel pour afficher un lieu dans le parcours
class ItineraryItem extends StatelessWidget {
  final ItineraryPlace place;
  final bool isLast;
  
  const ItineraryItem({
    Key? key,
    required this.place,
    this.isLast = false,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Conteneur d'icône
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: _getColorForPlaceType(place.type).withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _getColorForPlaceType(place.type),
              width: 1.5,
            ),
          ),
          child: Icon(
            place.icon,
            color: _getColorForPlaceType(place.type),
            size: 26,
          ),
        ),
        
        const SizedBox(width: 15),
        
        // Détails du lieu
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                place.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              
              const SizedBox(height: 3),
              
              Row(
                children: [
                  Text(
                    place.type,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                  
                  const SizedBox(width: 10),
                  
                  Text(
                    place.time,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        // Prix
        Text(
          place.price > 0 ? '${place.price.toStringAsFixed(0)} FCFA' : 'Gratuit',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
  
  // Récupère une couleur en fonction du type de lieu
  Color _getColorForPlaceType(String type) {
    switch (type.toLowerCase()) {
      case 'plage':
        return Colors.blue;
      case 'cinéma':
        return Colors.red;
      case 'restaurant':
        return Colors.orange;
      case 'bar':
        return Colors.purple;
      case 'club':
        return Colors.pink;
      default:
        return Colors.teal;
    }
  }
}
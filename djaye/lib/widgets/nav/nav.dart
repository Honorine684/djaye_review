import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';

class EnhancedGlassmorphicNavBar extends StatelessWidget {
  final List iconList;
  final List activeIconList;
  final int activeIndex;
  final Function(int) onTap;
  final NotchSmoothness notchSmoothness;
  
  const EnhancedGlassmorphicNavBar({
    super.key,
    required this.iconList,
    required this.activeIconList,
    required this.activeIndex,
    required this.onTap,
    this.notchSmoothness = NotchSmoothness.smoothEdge,
  });

  @override
  Widget build(BuildContext context) {
    // Détecter si le thème est sombre ou clair
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    // Adapter les couleurs en fonction du thème
    final backgroundColor = isDarkMode 
        ? Colors.black.withOpacity(0.1)
        : Colors.white.withOpacity(0.8); // Plus opaque en mode clair
    
    final borderColor = isDarkMode
        ? Colors.white.withOpacity(0.2)
        : Colors.black.withOpacity(0.1);
    
    final iconColor = isDarkMode
        ? Colors.white
        : Colors.black;
    
    final splashColor = isDarkMode
        ? Colors.purple.withOpacity(0.2)
        : Colors.purple.withOpacity(0.1);
    
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AnimatedBottomNavigationBar.builder(
          itemCount: iconList.length,
          activeIndex: activeIndex,
          gapLocation: GapLocation.center,
          notchSmoothness: NotchSmoothness.softEdge,
          onTap: onTap,
          backgroundColor: backgroundColor,
          splashColor: splashColor,
          splashRadius: 0,
          elevation: isDarkMode ? 0 : 1, // Un peu d'élévation en mode clair
          height: 70,
          borderWidth: 1.5,
          borderColor: borderColor,
          leftCornerRadius: 0,
          rightCornerRadius: 0,
          
          tabBuilder: (index, isActive) {
            final IconData iconData =
                isActive ? activeIconList[index] : iconList[index];
            
            final Color currentIconColor = isActive 
                ? Theme.of(context).colorScheme.primary  // Utiliser la couleur primaire pour les icônes actives
                : iconColor.withOpacity(isDarkMode ? 0.8 : 0.6); // Réduire l'opacité pour inactif
            
            return Icon(
              iconData,
              size: 24,
              color: currentIconColor,
            );
          },
        ),
      ),
    );
  }
}

class GlassmorphismFloatingButton extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final double size;

  const GlassmorphismFloatingButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.size = 65,
  });

  @override
  Widget build(BuildContext context) {
    // Adapter le FAB au thème également
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return SizedBox(
      width: size,
      height: size,
      child: FloatingActionButton(
        onPressed: onPressed,
        elevation: 8,
        highlightElevation: 12,
        backgroundColor: Colors.transparent,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDarkMode ? [
                Color(0xFFB57FFF),
                Color(0xFF7157FF),
              ] : [
                Color(0xFF9966FF),  // Couleurs légèrement ajustées pour le mode clair
                Color(0xFF6633FF),  // pour une meilleure visibilité
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: isDarkMode 
                    ? Colors.purple.withOpacity(0.4)
                    : Colors.purple.withOpacity(0.5),
                blurRadius: 12,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: size * 0.5,
          ),
        ),
      ),
    );
  }
}
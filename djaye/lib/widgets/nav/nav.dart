import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';

class EnhancedGlassmorphicNavBar extends StatelessWidget {
  final List<IconData> iconList;
  final List<IconData> activeIconList;
  final int activeIndex;
  final Function(int) onTap;
  final NotchSmoothness notchSmoothness;
  
  const EnhancedGlassmorphicNavBar({
    Key? key,
    required this.iconList,
    required this.activeIconList,
    required this.activeIndex,
    required this.onTap,
    this.notchSmoothness = NotchSmoothness.smoothEdge,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AnimatedBottomNavigationBar.builder(
          itemCount: iconList.length,
          
          activeIndex: activeIndex,
          gapLocation: GapLocation.center,
          notchSmoothness: NotchSmoothness.softEdge,
          onTap: onTap,
          backgroundColor: Colors.white.withOpacity(0.1),
          // activeColor: Colors.white,
          // inactiveColor: Colors.white.withOpacity(0.5),
          splashColor: Colors.purple.withOpacity(0.2),
          splashRadius: 0,
          elevation: 0,
          height: 70,
          borderWidth: 1.5,
          borderColor: Colors.white.withOpacity(0.2),
          // Pour l'effet de glassmorphisme
          leftCornerRadius: 0,
          rightCornerRadius: 0, 
          tabBuilder: (index, isActive) {
          final IconData iconData =
              isActive ? activeIconList[index] : iconList[index];
          return Icon(iconData,
              size: 24,
              // color: isActive
              //     ? Theme.of(context).colorScheme.secondary
              //     : Theme.of(context).colorScheme.onPrimary)
              color: Colors.white,);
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
    Key? key,
    required this.onPressed,
    required this.icon,
    this.size = 65,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
              colors: [
                Color(0xFFB57FFF),
                Color(0xFF7157FF),
              ],
            ),
            /* boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.4),
                blurRadius: 12,
                spreadRadius: 4,
              ),
            ], */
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


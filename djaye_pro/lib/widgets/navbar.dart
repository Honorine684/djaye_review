import 'dart:ui';
import 'package:flutter/material.dart';

class FuturisticNavBar extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onTap;
  final List<IconData> icons;
  final Color primaryColor;
  final Color backgroundColor;

  const FuturisticNavBar({
    Key? key,
    required this.selectedIndex,
    required this.onTap,
    required this.icons,
    this.primaryColor = const Color(0xFFE94D97), 
    this.backgroundColor = const Color(0xFF0F0B16), 
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      margin: const EdgeInsets.only(left: 15, right: 15, bottom: 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.3),
            // color: Colors.white,
            blurRadius: 15,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  backgroundColor.withOpacity(0.7),
                  backgroundColor.withOpacity(0.5),
                ],
              ),
              border: Border.all(
                color: primaryColor.withOpacity(0.2),
            // color: Colors.white,

                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                icons.length,
                (index) => _buildNavItem(index),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index) {
    final bool isSelected = selectedIndex == index;
    
    
    if (index == 1 && icons.length > 3) {
      return Row(
        children: [
          _buildNavButton(index, isSelected),
          const SizedBox(width: 60), 
          _buildNavButton(index + 1, selectedIndex == index + 1),
        ],
      );
    }
    
    
    if (index == 2 && icons.length > 3) {
      return const SizedBox.shrink();
    }

    return _buildNavButton(index, isSelected);
  }

  Widget _buildNavButton(int index, bool isSelected) {
    return GestureDetector(
      onTap: () => onTap(index),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected 
              ? primaryColor.withOpacity(0.2)
              : Colors.transparent,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.8),
                    // color: Colors.white.withOpacity(1),
                    // blurRadius: 10,
                    // spreadRadius: 1,
                  )
                ]
              : null,
        ),
        child: Icon(
          icons[index],
          color: isSelected 
              ? Colors.white.withOpacity(0.8)
              : Colors.white.withOpacity(1), //0.7
          size: 26,
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'dart:ui';

class GlassmorphicEmojiIcon extends StatelessWidget {
  final String emoji;
  final String label;
  final List<Color> colors;
  final double size;
  final VoidCallback? onTap;
  final bool isSelected;
  final bool isDark;

  const GlassmorphicEmojiIcon({
    super.key,
    required this.emoji,
    required this.label,
    required this.colors,
    this.size = 70.0,
    this.onTap,
    this.isSelected = false,
    required this.isDark,
  });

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
            child: SizedBox(
              width: adjustedSize,
              height: adjustedSize,
              child: isDark 
                ? _buildDarkModeIcon(adjustedSize)
                : _buildLightModeIcon(adjustedSize),
            ),
          ),
          SizedBox(height: 4), 
          SizedBox(
            width: adjustedSize,
            child: Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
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

  Widget _buildDarkModeIcon(double adjustedSize) {
    
    return Stack(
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
        Center(
          child: Text(
            emoji,
            style: TextStyle(
              fontSize: adjustedSize * 0.45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLightModeIcon(double adjustedSize) {
    
    return Stack(
      children: [
        
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(adjustedSize * 0.25),
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 0.6,
              colors: colors.length >= 2 
                ? [colors[0].withOpacity(0.8), colors[0].withOpacity(0.25)] 
                : [colors[0].withOpacity(0.8), colors[0].withOpacity(0.25)],
              stops: const [0.0, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        
        
        if (isSelected)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(adjustedSize * 0.25),
              border: Border.all(
                color: Colors.white,
                width: 2.0,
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
    );
  }
}

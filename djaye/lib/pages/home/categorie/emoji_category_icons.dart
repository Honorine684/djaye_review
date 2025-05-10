import 'package:flutter/material.dart';
import 'dart:ui';

class GlassmorphicEmojiIcon extends StatefulWidget {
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
  State<GlassmorphicEmojiIcon> createState() => _GlassmorphicEmojiIconState();
}

class _GlassmorphicEmojiIconState extends State<GlassmorphicEmojiIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adjustedSize = widget.size * 0.95;
    
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: adjustedSize + 20, 
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: widget.onTap,
            onTapDown: (_) => _controller.forward(),
            onTapUp: (_) => _controller.reverse(),
            onTapCancel: () => _controller.reverse(),
            child: AnimatedBuilder(
              animation: _scaleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: SizedBox(
                    width: adjustedSize,
                    height: adjustedSize,
                    child: widget.isDark 
                      ? _buildDarkModeIcon(adjustedSize)
                      : _buildLightModeIcon(adjustedSize),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 6), 
          SizedBox(
            width: adjustedSize,
            child: Text(
              widget.label,
              style: TextStyle(
                color: widget.isDark ? Colors.white : Colors.black87,
                fontSize: 11, 
                fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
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
                  color: widget.isSelected 
                    ? Colors.white.withOpacity(0.7) 
                    : Colors.white.withOpacity(0.2),
                  width: widget.isSelected ? 2.0 : 1.5,
                ),
                boxShadow: widget.isSelected
                  ? [
                      BoxShadow(
                        color: widget.colors[0].withOpacity(0.5),
                        blurRadius: 15,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
              ),
            ),
          ),
        ),
        Center(
          child: Text(
            widget.emoji,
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
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.colors.length >= 2 
                ? [widget.colors[0].withOpacity(0.7), widget.colors[1].withOpacity(0.3)] 
                : [widget.colors[0].withOpacity(0.7), widget.colors[0].withOpacity(0.3)],
            ),
            boxShadow: [
              BoxShadow(
                color: widget.colors[0].withOpacity(0.35),
                blurRadius: 10,
                spreadRadius: 1,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.9),
                blurRadius: 6,
                spreadRadius: -1,
                offset: const Offset(0, -1),
              ),
            ],
            border: Border.all(
              color: Colors.white.withOpacity(0.7),
              width: 1.5,
            ),
          ),
        ),
        
        // Effet de brillance
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: adjustedSize * 0.35,
          child: ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(adjustedSize * 0.25),
              topRight: Radius.circular(adjustedSize * 0.25),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withOpacity(0.5), Colors.white.withOpacity(0.0)],
                ),
              ),
            ),
          ),
        ),
        
        // Bordure si sélectionné
        if (widget.isSelected)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(adjustedSize * 0.25),
              border: Border.all(
                color: widget.colors[0],
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.colors[0].withOpacity(0.5),
                  blurRadius: 8,
                  spreadRadius: 0,
                ),
              ],
            ),
          ),
        
        // Emoji
        Center(
          child: Text(
            widget.emoji,
            style: TextStyle(
              fontSize: adjustedSize * 0.45,
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 1,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
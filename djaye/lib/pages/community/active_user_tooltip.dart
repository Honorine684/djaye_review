import 'package:djaye/utils/mood_emojis.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ActiveUserWidget extends StatefulWidget {
  final Map<String, dynamic> user;
  final double size;
  final AnimationController animationController;

  const ActiveUserWidget({
    Key? key,
    required this.user,
    this.size = 70,
    required this.animationController,
  }) : super(key: key);

  @override
  State<ActiveUserWidget> createState() => _ActiveUserWidgetState();
}

class _ActiveUserWidgetState extends State<ActiveUserWidget> {
  final GlobalKey _avatarKey = GlobalKey();
  OverlayEntry? _overlayEntry;
  bool _isShowingTooltip = false;

  @override
  void dispose() {
    _removeTooltip();
    super.dispose();
  }

  void _removeTooltip() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isShowingTooltip = false;
  }

  void _showTooltip() {
    if (_isShowingTooltip) {
      _removeTooltip();
      return;
    }

    final RenderBox? renderBox = _avatarKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: position.dx - 60, 
        top: position.dy - 80, 
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 180,
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.primary.withOpacity(0.9),
                  Theme.of(context).colorScheme.secondary.withOpacity(0.9),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.directions_walk,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Parcours en cours',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.place,
                        color: Colors.white,
                        size: 14,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.user['currentPath'] ?? 'Parcours inconnu',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    
                    GestureDetector(
                      onTap: () {
                        _removeTooltip();
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Voir le parcours de ${widget.user['name']}')),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Voir',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    
                    
                    GestureDetector(
                      onTap: () {
                        _removeTooltip();
                        
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Rejoindre ${widget.user['name']} dans son parcours')),
                        );
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Rejoindre',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    _isShowingTooltip = true;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final isActive = user['isActive'] as bool;
    final avatarSize = widget.size * 0.8;
    
    
    final String mood = user['mood'] ?? (isActive ? 
      ['Joyeux', 'Énergique', 'Festif', 'Curieux', 'Aventureux'][user['name'].hashCode % 5] : '');
    
    
    final moodColor = isActive ? Color(MoodUtils.getMoodColor(mood)) : Colors.transparent;
    final moodEmoji = isActive ? MoodUtils.getMoodEmoji(mood) : '';
    
    return GestureDetector(
      onTap: isActive ? _showTooltip : null,
      child: Container(
        width: widget.size,
        child: Column(
          children: [
            Stack(
              key: _avatarKey,
              children: [
                
                if (isActive)
                  AnimatedBuilder(
                    animation: widget.animationController,
                    builder: (context, child) {
                      return Container(
                        height: avatarSize + 4,
                        width: avatarSize + 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(
                            center: Alignment.center,
                            startAngle: 0,
                            endAngle: 3.14 * 2 * widget.animationController.value,
                            colors: [
                              moodColor.withOpacity(0.1),
                              moodColor.withOpacity(0.9),
                              moodColor.withOpacity(0.1),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: moodColor.withOpacity(0.3 + (0.2 * widget.animationController.value)),
                              blurRadius: 8 + (widget.animationController.value * 4),
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  
                
                Container(
                  height: avatarSize,
                  width: avatarSize,
                  margin: EdgeInsets.all(isActive ? 2 : 0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white, 
                      width: 2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(avatarSize / 2),
                    child: CachedNetworkImage(
                      imageUrl: user['avatar'],
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[300],
                      ),
                      errorWidget: (context, url, error) => Icon(Icons.error),
                    ),
                  ),
                ),
                
                
                if (isActive)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: AnimatedBuilder(
                      animation: widget.animationController,
                      builder: (context, child) {
                        return Container(
                          height: 22,
                          width: 22,
                          decoration: BoxDecoration(
                            color: moodColor.withOpacity(0.8 + (0.2 * widget.animationController.value)),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: moodColor.withOpacity(0.4),
                                blurRadius: 4,
                                spreadRadius: 0,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              moodEmoji,
                              style: TextStyle(
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
            SizedBox(height: 4),
            Text(
              user['name'],
              style: TextStyle(
                fontSize: 12,
                color: Colors.black,
                
              ),
              overflow: TextOverflow.ellipsis,
            ),
            /* isActive
                ? Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: moodColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      mood,
                      style: TextStyle(
                        fontSize: 10,
                        color: moodColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                : Text(
                    '${user['age']}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ), */
          ],
        ),
      ),
    );
  }
}
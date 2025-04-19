import 'package:djaye/utils/mood_emojis.dart';
import 'package:flutter/material.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class MoodSelectionDialog extends StatefulWidget {
  final String? currentMood;
  final Function(String) onMoodSelected;

  const MoodSelectionDialog({
    Key? key,
    this.currentMood,
    required this.onMoodSelected,
  }) : super(key: key);

  @override
  State<MoodSelectionDialog> createState() => _MoodSelectionDialogState();
}

class _MoodSelectionDialogState extends State<MoodSelectionDialog>
    with SingleTickerProviderStateMixin {
  String? selectedMood;
  late AnimationController _animationController;
  
  // Utilisation de la liste des humeurs depuis MoodUtils
  final List<Map<String, dynamic>> moods = MoodUtils.getAllMoods();

  @override
  void initState() {
    super.initState();
    selectedMood = widget.currentMood;
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _selectMood(String mood) {
    setState(() {
      selectedMood = mood;
    });
    
    // Notification au parent après un court délai pour l'effet visuel
    Future.delayed(Duration(milliseconds: 300), () {
      widget.onMoodSelected(mood);
      Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Fond semi-transparent pour fermer en cliquant à l'extérieur
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              color: Colors.black.withOpacity(0.4),
            ),
          ),
          
          // Contenu du dialogue
          Center(
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0, 0.3),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: _animationController,
                curve: Curves.easeOutBack,
              )),
              child: FadeTransition(
                opacity: _animationController,
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: 24),
                  padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Comment vous sentez-vous aujourd\'hui ?',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: DjayeColors.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Votre humeur influence les recommandations',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 24),
                      
                      // Grille d'humeurs
                      Container(
                        height: MediaQuery.of(context).size.height * 0.4,
                        child: GridView.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            childAspectRatio: 0.8,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: moods.length,
                          itemBuilder: (context, index) {
                            final mood = moods[index];
                            final moodName = mood['name'] as String;
                            final isSelected = selectedMood == moodName;
                            
                            return _buildMoodItem(
                              mood: moodName,
                              emoji: mood['icon'] as String,
                              color: Color(mood['color'] as int),
                              isSelected: isSelected,
                              index: index,
                            );
                          },
                        ),
                      ),
                      
                      SizedBox(height: 16),
                      
                      // Bouton pour fermer sans sélection
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey[600],
                        ),
                        child: Text('Annuler'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMoodItem({
    required String mood,
    required String emoji,
    required Color color,
    required bool isSelected,
    required int index,
  }) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        final delay = index * 0.05;
        final animation = Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Interval(delay, delay + 0.5, curve: Curves.easeOut),
          ),
        );
        
        return Opacity(
          opacity: animation.value,
          child: Transform.scale(
            scale: 0.5 + (0.5 * animation.value),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTap: () => _selectMood(mood),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? Colors.white : color.withOpacity(0.3),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.4),
                      blurRadius: 8,
                      spreadRadius: 2,
                    )
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                emoji,
                style: TextStyle(fontSize: 28),
              ),
              SizedBox(height: 4),
              Text(
                mood,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.black87,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:djaye/pages/mood/mood_selection_screen.dart';
import 'package:djaye/utils/mood_emojis.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class CurrentMoodWidget extends StatefulWidget {
  final bool showChangeOption;
  final double size;
  
  const CurrentMoodWidget({
    Key? key,
    this.showChangeOption = true,
    this.size = 80,
  }) : super(key: key);

  @override
  State<CurrentMoodWidget> createState() => _CurrentMoodWidgetState();
}

class _CurrentMoodWidgetState extends State<CurrentMoodWidget> with SingleTickerProviderStateMixin {
  String? _currentMood;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  Map<String, dynamic> _moodData = {};
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    );
    
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut)
    );
    
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn)
    );
    
    _loadCurrentMood();
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  Future<void> _loadCurrentMood() async {
    final mood = await MoodService.getCurrentMood();
    if (mounted) {
      setState(() {
        _currentMood = mood;
        if (mood != null) {
          _moodData = MoodService.getSuggestionsForMood(mood);
        }
        _animationController.forward();
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (_currentMood == null) {
      return SizedBox();
    }
    
    final moodEmoji = MoodUtils.getMoodEmoji(_currentMood ?? '');
    final moodColor = Color(_moodData['mood_color'] ?? 0xFF6C4BFB);
    
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: GestureDetector(
              onTap: widget.showChangeOption ? _showChangeMoodDialog : null,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      moodColor.withOpacity(0.8),
                      moodColor,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: moodColor.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      moodEmoji,
                      style: TextStyle(
                        fontSize: widget.size * 0.4,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      _currentMood ?? '',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: widget.size * 0.14,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
  
  void _showChangeMoodDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MoodSelectionScreen(),
      ),
    ).then((_) {
      _loadCurrentMood();
    });
  }
  
}

class MoodBasedSuggestions extends StatefulWidget {
  const MoodBasedSuggestions({Key? key}) : super(key: key);

  @override
  State<MoodBasedSuggestions> createState() => _MoodBasedSuggestionsState();
}

class _MoodBasedSuggestionsState extends State<MoodBasedSuggestions> with SingleTickerProviderStateMixin {
  String? _currentMood;
  Map<String, dynamic> _moodSuggestions = {};
  bool _isLoading = true;
  late AnimationController _animationController;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _loadMoodSuggestions();
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  Future<void> _loadMoodSuggestions() async {
    final mood = await MoodService.getCurrentMood();
    if (mounted) {
      setState(() {
        _currentMood = mood;
        if (mood != null) {
          _moodSuggestions = MoodService.getSuggestionsForMood(mood);
        }
        _isLoading = false;
      });
      _animationController.forward();
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingState();
    }
    
    if (_currentMood == null) {
      return _buildNoMoodState();
    }
    
    final places = _moodSuggestions['places'] as List<dynamic>? ?? [];
    final activities = _moodSuggestions['activities'] as List<dynamic>? ?? [];
    final moodColor = Color(_moodSuggestions['mood_color'] ?? 0xFF6C4BFB);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Row(
            children: [
              CurrentMoodWidget(
                showChangeOption: true, 
                size: 50,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Suggestions pour vous',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      'Basé sur votre humeur $_currentMood',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        // Lieux suggérés
        if (places.isNotEmpty) _buildSuggestionSection(
          title: 'Lieux recommandés',
          items: places.cast<String>(),
          color: moodColor,
          iconData: Icons.place,
        ),
        
        // Activités suggérées
        if (activities.isNotEmpty) _buildSuggestionSection(
          title: 'Activités pour vous',
          items: activities.cast<String>(),
          color: moodColor,
          iconData: Icons.local_activity,
        ),
      ],
    );
  }
  
  Widget _buildSuggestionSection({
    required String title,
    required List<String> items,
    required Color color,
    required IconData iconData,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Icon(iconData, color: color, size: 20),
              SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 140,
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            itemBuilder: (context, index) {
              return AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  final delay = index * 0.2;
                  final animation = Tween<double>(begin: 0.0, end: 1.0).animate(
                    CurvedAnimation(
                      parent: _animationController,
                      curve: Interval(delay, delay + 0.4, curve: Curves.easeOut),
                    ),
                  );
                  
                  return Transform.translate(
                    offset: Offset(50 * (1 - animation.value), 0),
                    child: Opacity(
                      opacity: animation.value,
                      child: child,
                    ),
                  );
                },
                child: Container(
                  width: 180,
                  margin: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: color.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _getIconForSuggestion(items[index]),
                        size: 40,
                        color: color,
                      ),
                      SizedBox(height: 12),
                      Text(
                        items[index],
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Explorer ${items[index]}'))
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: color,
                          foregroundColor: Colors.white,
                          minimumSize: Size(100, 30),
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          elevation: 0,
                        ),
                        child: Text('Explorer'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  
  IconData _getIconForSuggestion(String suggestion) {
    final lowercaseSuggestion = suggestion.toLowerCase();
    
    if (lowercaseSuggestion.contains('plage')) return Icons.beach_access;
    if (lowercaseSuggestion.contains('parc')) return Icons.park;
    if (lowercaseSuggestion.contains('restaurant') || lowercaseSuggestion.contains('manger')) return Icons.restaurant;
    if (lowercaseSuggestion.contains('café')) return Icons.coffee;
    if (lowercaseSuggestion.contains('musée') || lowercaseSuggestion.contains('galerie')) return Icons.museum;
    if (lowercaseSuggestion.contains('sport') || lowercaseSuggestion.contains('gym')) return Icons.fitness_center;
    if (lowercaseSuggestion.contains('concert') || lowercaseSuggestion.contains('musique')) return Icons.music_note;
    if (lowercaseSuggestion.contains('cinéma') || lowercaseSuggestion.contains('film')) return Icons.movie;
    if (lowercaseSuggestion.contains('shopping') || lowercaseSuggestion.contains('boutique')) return Icons.shopping_bag;
    if (lowercaseSuggestion.contains('spa') || lowercaseSuggestion.contains('massage')) return Icons.spa;
    if (lowercaseSuggestion.contains('bar')) return Icons.local_bar;
    if (lowercaseSuggestion.contains('randonnée')) return Icons.hiking;
    
    return Icons.place;
  }
  
  Widget _buildLoadingState() {
    return Container(
      padding: EdgeInsets.all(16),
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
  
  Widget _buildNoMoodState() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.mood,
              size: 48,
              color: Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Définissez votre humeur pour recevoir des suggestions personnalisées',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => MoodSelectionScreen()),
                ).then((_) => _loadMoodSuggestions());
              },
              child: Text('Définir mon humeur'),
            ),
          ],
        ),
      ),
    );
  }
}
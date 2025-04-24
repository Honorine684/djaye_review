import 'package:flutter/material.dart';

class TagsData {
  static const List<Map<String, dynamic>> categories = [
    {
      'name': 'Ambiance',
      'icon': Icons.nightlife,
      'tags': [
        'Calme',
        'Animé',
        'Intime',
        'Festif',
        'Romantique',
        'Familial',
        'Branché',
        'Traditionnel',
        'Élégant',
        'Décontracté',
      ],
    },
    {
      'name': 'Activités',
      'icon': Icons.directions_run,
      'tags': [
        'Sport',
        'Culture',
        'Shopping',
        'Détente',
        'Gastronomie',
        'Musique',
        'Danse',
        'Jeux',
        'Art',
        'Nature',
      ],
    },
    {
      'name': 'Caractéristiques',
      'icon': Icons.category,
      'tags': [
        'Vue panoramique',
        'En plein air',
        'Climatisé',
        'Accès handicapés',
        'Wi-Fi gratuit',
        'Parking',
        'Terrasse',
        'Piscine',
        'Plage privée',
        'Prix abordable',
      ],
    },
    {
      'name': 'Spécificités locales',
      'icon': Icons.location_city,
      'tags': [
        'Cuisine béninoise',
        'Artisanat local',
        'Patrimoine historique',
        'Site naturel',
        'Produits locaux',
        'Festival saisonnier',
        'Musique traditionnelle',
        'Éco-responsable',
        'Communautaire',
        'Point de vue',
      ],
    },
  ];

  static Map<String, List<String>> moodTags = {
    'Joyeux': [
      'Animé',
      'Festif',
      'Musique',
      'Danse',
      'En plein air',
      'Familial',
      'Branché',
      'Vue panoramique',
    ],
    'Énergique': [
      'Sport',
      'Danse',
      'Festif',
      'Animé',
      'En plein air',
      'Prix abordable',
      'Branché',
      'Musique',
    ],
  };

  static Map<String, String> tagEmojis = {
    'Calme': '😌',
    'Animé': '🎭',
    'Intime': '🤫',
    'Festif': '🎉',
    'Romantique': '❤️',
    'Familial': '👨‍👩‍👧‍👦',
    'Branché': '🔥',
    'Traditionnel': '🏺',
    'Élégant': '✨',
    'Décontracté': '😎',
    
    'Sport': '⚽',
    'Culture': '🏛️',
    'Shopping': '🛍️',
    'Détente': '🧘',
    'Gastronomie': '🍽️',
    'Musique': '🎵',
    'Danse': '💃',
    'Jeux': '🎮',
    'Art': '🎨',
    'Nature': '🌳',
    
    'Vue panoramique': '🏞️',
    'En plein air': '☀️',
    'Climatisé': '❄️',
    'Accès handicapés': '♿',
    'Wi-Fi gratuit': '📶',
    'Parking': '🅿️',
    'Terrasse': '🪑',
    'Piscine': '🏊',
    'Plage privée': '🏖️',
    'Prix abordable': '💰',
    
    'Cuisine béninoise': '🇧🇯',
    'Artisanat local': '🧶',
    'Patrimoine historique': '🏛️',
    'Site naturel': '🌄',
    'Produits locaux': '🥑',
    'Festival saisonnier': '🎪',
    'Musique traditionnelle': '🪘',
    'Éco-responsable': '♻️',
    'Communautaire': '🤝',
    'Point de vue': '📸',
  };

  static String getEmojiForTag(String tag) {
    return tagEmojis[tag] ?? '🏷️';
  }

  static List<String> getTagsForMood(String mood) {
    return moodTags[mood] ?? [];
  }

  static List<String> getMoodsForTag(String tag) {
    List<String> moods = [];
    moodTags.forEach((mood, tags) {
      if (tags.contains(tag)) {
        moods.add(mood);
      }
    });
    return moods;
  }
}

class TagSelectionWidget extends StatefulWidget {
  final List<String> initialSelectedTags;
  final Function(List<String>) onTagsChanged;
  final bool isEditMode;

  const TagSelectionWidget({
    super.key,
    required this.initialSelectedTags,
    required this.onTagsChanged,
    this.isEditMode = false,
  });

  @override
  State<TagSelectionWidget> createState() => _TagSelectionWidgetState();
}

class _TagSelectionWidgetState extends State<TagSelectionWidget> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<String> _selectedTags;
  late TextEditingController _searchController;
  String _searchQuery = '';
  final Duration _animationDuration = const Duration(milliseconds: 300);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: TagsData.categories.length + 1, 
      vsync: this,
    );
    _selectedTags = List.from(widget.initialSelectedTags);
    _searchController = TextEditingController();
    
    if (widget.isEditMode) {
      // Charger les tags sélectionnés en mode édition
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onTagsChanged(_selectedTags);
      });
    }
  }

  @override
  void didUpdateWidget(TagSelectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSelectedTags != widget.initialSelectedTags) {
      setState(() {
        _selectedTags = List.from(widget.initialSelectedTags);
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<String> _filterTags(List<String> tags) {
    if (_searchQuery.isEmpty) return tags;
    
    return tags.where((tag) => 
      tag.toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }

  List<String> _getAllTags() {
    List<String> allTags = [];
    for (var category in TagsData.categories) {
      allTags.addAll(category['tags'] as List<String>);
    }
    return allTags;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        _buildSearchBar(),
        _buildTabBar(),
        _buildTagsContent(),
        _buildSelectedTags(),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Icon(
            Icons.sell_outlined,
            color: Theme.of(context).colorScheme.primary,
            size: 24,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isEditMode ? 'Modifier les tags du lieu' : 'Tags du lieu',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  widget.isEditMode 
                    ? 'Modifiez les tags pour mieux recommander ce lieu'
                    : 'Ajoutez des tags pour mieux recommander ce lieu',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${_selectedTags.length}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Rechercher un tag...',
          hintStyle: TextStyle(color: Colors.grey),
          prefixIcon: Icon(Icons.search, color: Colors.grey),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    setState(() {
                      _searchController.clear();
                      _searchQuery = '';
                    });
                  },
                  child: Icon(Icons.clear, color: Colors.grey),
                )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 12),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        indicatorColor: Theme.of(context).colorScheme.primary,
        labelColor: Theme.of(context).colorScheme.primary,
        unselectedLabelColor: Colors.grey[600],
        tabs: [
          Tab(
            icon: Icon(Icons.all_inclusive),
            text: 'Tous',
          ),
          ...TagsData.categories.map((category) {
            return Tab(
              icon: Icon(category['icon'] as IconData),
              text: category['name'] as String,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTagsContent() {
    return SizedBox(
      height: 220,
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildTagGrid(_filterTags(_getAllTags())),
          
          ...TagsData.categories.map((category) {
            return _buildTagGrid(_filterTags(category['tags'] as List<String>));
          }),
        ],
      ),
    );
  }

  Widget _buildTagGrid(List<String> tags) {
    if (tags.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 48,
              color: Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Aucun tag trouvé',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2.5,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: tags.length,
      itemBuilder: (context, index) {
        final tag = tags[index];
        final isSelected = _selectedTags.contains(tag);
        final emoji = TagsData.getEmojiForTag(tag);
        
        final associatedMoods = TagsData.getMoodsForTag(tag);
        final hasAssociatedMoods = associatedMoods.isNotEmpty;
        
        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedTags.remove(tag);
              } else {
                _selectedTags.add(tag);
              }
            });
            widget.onTagsChanged(_selectedTags);
          },
          child: AnimatedSize(
            duration: _animationDuration,
            curve: Curves.easeInOut,
            child: Container(
              decoration: BoxDecoration(
                color: isSelected 
                  ? Theme.of(context).colorScheme.primary 
                  : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected 
                    ? Theme.of(context).colorScheme.primary 
                    : Colors.grey[300]!,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            emoji,
                            style: TextStyle(fontSize: 14),
                          ),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.black87,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  if (hasAssociatedMoods && !isSelected)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.secondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSelectedTags() {
    if (_selectedTags.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          'Aucun tag sélectionné',
          style: TextStyle(
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tags sélectionnés:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _selectedTags.map((tag) {
              final emoji = TagsData.getEmojiForTag(tag);
              
              return AnimatedSize(
                duration: _animationDuration,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        emoji,
                        style: TextStyle(fontSize: 14),
                      ),
                      SizedBox(width: 4),
                      Text(
                        tag,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedTags.remove(tag);
                          });
                          widget.onTagsChanged(_selectedTags);
                        },
                        child: Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: 16),
          _buildMoodAssociations(),
        ],
      ),
    );
  }

  Widget _buildMoodAssociations() {
    Map<String, int> moodFrequency = {};
    
    for (String tag in _selectedTags) {
      final moodsForTag = TagsData.getMoodsForTag(tag);
      for (String mood in moodsForTag) {
        moodFrequency[mood] = (moodFrequency[mood] ?? 0) + 1;
      }
    }
    
    List<MapEntry<String, int>> sortedMoods = moodFrequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    if (sortedMoods.isEmpty) {
      return SizedBox();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ce lieu sera recommandé pour ces humeurs:',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: sortedMoods.take(5).map((entry) {
            return AnimatedSize(
              duration: _animationDuration,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.secondary.withOpacity(0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _getMoodEmoji(entry.key),
                      style: TextStyle(fontSize: 14),
                    ),
                    SizedBox(width: 4),
                    Text(
                      entry.key,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  String _getMoodEmoji(String mood) {
    switch (mood) {
      case 'Joyeux': return '😊';
      case 'Énergique': return '🔥';
      case 'Calme': return '😌';
      case 'Curieux': return '🤔';
      case 'Fatigué': return '😴';
      case 'Festif': return '🎉';
      case 'Gourmand': return '😋';
      case 'Stressé': return '😰';
      case 'Romantique': return '❤️';
      case 'Nostalgique': return '🥲';
      case 'Aventureux': return '🧗';
      case 'Créatif': return '🎨';
      case 'Social': return '👥';
      case 'Méditatif': return '🧘';
      case 'Productif': return '💼';
      case 'Rêveur': return '✨';
      default: return '';
    }
  }
}
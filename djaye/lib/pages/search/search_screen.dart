import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/components/voice_input_button.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class SearchScreen extends StatefulWidget {
  final String query;
  
  const SearchScreen({
    Key? key,
    required this.query,
  }) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late TextEditingController _searchController;
  bool _isSearching = false;
  final _formKey = GlobalKey<FormState>();

  
  final _budgetController = TextEditingController();
  final _locationController = TextEditingController();
  bool _useCurrentLocation = true;
  String _selectedTime = 'Après-midi';
  List<String> _selectedActivities = [];
  
  
  final List<String> _timeOptions = [
    'Matin',
    'Après-midi',
    'Soirée',
    'Journée entière',
  ];
  
  final List<String> _activityOptions = [
    'Restauration',
    'Shopping',
    'Culture',
    'Nature',
    'Bien-être',
    'Sport',
    'Divertissement',
    'Événement',
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.query);
    
    
    _parseInitialQuery();
  }

  void _parseInitialQuery() {
    final query = widget.query.toLowerCase();
    
    
    final budgetRegex = RegExp(r'(\d+)(?:\s?k)?(?:\s?fcfa|\s?cfa|\s?f)');
    final budgetMatch = budgetRegex.firstMatch(query);
    if (budgetMatch != null) {
      _budgetController.text = budgetMatch.group(1) ?? '';
    }
    
    
    final cities = ['cotonou', 'porto-novo', 'parakou', 'abomey', 'ouidah', 'ganvié'];
    for (final city in cities) {
      if (query.contains(city)) {
        _locationController.text = city[0].toUpperCase() + city.substring(1);
        _useCurrentLocation = false;
        break;
      }
    }
    
    
    if (query.contains('matin')) {
      _selectedTime = 'Matin';
    } else if (query.contains('soir') || query.contains('nuit')) {
      _selectedTime = 'Soirée';
    } else if (query.contains('journée')) {
      _selectedTime = 'Journée entière';
    }
    
    
    if (query.contains('manger') || query.contains('restaurant') || query.contains('cuisine')) {
      _selectedActivities.add('Restauration');
    }
    if (query.contains('acheter') || query.contains('boutique') || query.contains('shopping')) {
      _selectedActivities.add('Shopping');
    }
    if (query.contains('musée') || query.contains('histoire') || query.contains('art')) {
      _selectedActivities.add('Culture');
    }
    if (query.contains('plage') || query.contains('nature') || query.contains('parc')) {
      _selectedActivities.add('Nature');
    }
    if (query.contains('détente') || query.contains('massage') || query.contains('spa')) {
      _selectedActivities.add('Bien-être');
    }
    if (query.contains('sport') || query.contains('activité physique')) {
      _selectedActivities.add('Sport');
    }
    if (query.contains('concert') || query.contains('festival') || query.contains('événement')) {
      _selectedActivities.add('Événement');
    }
    if (query.contains('cinéma') || query.contains('divertir') || query.contains('jeu')) {
      _selectedActivities.add('Divertissement');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _budgetController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isSearching = true;
    });
    
    try {
      
      await Future.delayed(Duration(seconds: 2));
      
      if (mounted) {
        
        /* Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ItineraryResultsScreen(
              query: _searchController.text,
              budget: int.tryParse(_budgetController.text) ?? 0,
              location: _useCurrentLocation ? 'Position actuelle' : _locationController.text,
              timeOfDay: _selectedTime,
              activities: _selectedActivities,
            ),
          ),
        ); */
      }
    } catch (e) {
      print('Erreur lors de la recherche: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Une erreur est survenue lors de la recherche'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDarkMode
                ? [DjayeColors.darkBackground, Color(0xFF120D22)]
                : [Color(0xFFF5F8FF), Color(0xFFE9EEFF)],
          ),
        ),
        child: Stack(
          children: [
            
            Positioned(
              top: -screenSize.height * 0.1,
              left: -screenSize.width * 0.3,
              child: Container(
                width: screenSize.width * 0.6,
                height: screenSize.width * 0.6,
                decoration: BoxDecoration(
                  color: DjayeColors.primary.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: -screenSize.height * 0.05,
              right: -screenSize.width * 0.2,
              child: Container(
                width: screenSize.width * 0.5,
                height: screenSize.width * 0.5,
                decoration: BoxDecoration(
                  color: DjayeColors.secondary.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            
            
            SafeArea(
              child: Column(
                children: [
                  
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
                    child: Row(
                      children: [
                        
                        GlassmorphicContainer(
                          width: 50,
                          height: 50,
                          borderRadius: 25,
                          blur: 10,
                          opacity: 0.1,
                          child: IconButton(
                            icon: Icon(Icons.arrow_back),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        
                        SizedBox(width: 12),
                        
                        
                        Expanded(
                          child: GlassmorphicContainer(
                            height: 50,
                            borderRadius: 25,
                            blur: 10,
                            opacity: 0.1,
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: "Que voulez-vous faire aujourd'hui ?",
                                prefixIcon: Icon(Icons.search),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 20),
                              ),
                              onSubmitted: (_) => _performSearch(),
                            ),
                          ),
                        ),
                        
                        SizedBox(width: 12),
                        
                        
                        VoiceInputButton(
                          onVoiceInput: (String text) {
                            setState(() {
                              _searchController.text = text;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  
                  
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 24),
                            
                            
                            Text(
                              "Personnalisez votre recherche",
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            
                            SizedBox(height: 8),
                            
                            Text(
                              "Ajoutez des filtres pour obtenir des résultats plus précis",
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).textTheme.bodySmall?.color,
                              ),
                            ),
                            
                            SizedBox(height: 32),
                            
                            
                            Text(
                              "Budget",
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            
                            SizedBox(height: 12),
                            
                            GlassmorphicContainer(
                              blur: 10,
                              opacity: 0.1,
                              borderRadius: 12,
                              padding: EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Combien souhaitez-vous dépenser ?",
                                    style: TextStyle(
                                      color: Theme.of(context).textTheme.bodySmall?.color,
                                    ),
                                  ),
                                  
                                  SizedBox(height: 12),
                                  
                                  TextFormField(
                                    controller: _budgetController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: 'Budget en FCFA',
                                      hintText: 'Ex: 5000',
                                      suffixText: 'FCFA',
                                      filled: true,
                                      fillColor: isDarkMode 
                                          ? Colors.black12 
                                          : Colors.white.withOpacity(0.7),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Veuillez entrer un budget';
                                      }
                                      final budget = int.tryParse(value);
                                      if (budget == null || budget <= 0) {
                                        return 'Veuillez entrer un montant valide';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            
                            SizedBox(height: 24),
                            
                            
                            Text(
                              "Localisation",
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            
                            SizedBox(height: 12),
                            
                            GlassmorphicContainer(
                              blur: 10,
                              opacity: 0.1,
                              borderRadius: 12,
                              padding: EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  
                                  InkWell(
                                    onTap: () {
                                      setState(() {
                                        _useCurrentLocation = true;
                                      });
                                    },
                                    child: Row(
                                      children: [
                                        Radio<bool>(
                                          value: true,
                                          groupValue: _useCurrentLocation,
                                          onChanged: (value) {
                                            setState(() {
                                              _useCurrentLocation = true;
                                            });
                                          },
                                          activeColor: DjayeColors.primary,
                                        ),
                                        Text('Utiliser ma position actuelle'),
                                        Spacer(),
                                        Icon(
                                          Icons.my_location,
                                          color: DjayeColors.primary,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                  
                                  
                                  InkWell(
                                    onTap: () {
                                      setState(() {
                                        _useCurrentLocation = false;
                                      });
                                    },
                                    child: Row(
                                      children: [
                                        Radio<bool>(
                                          value: false,
                                          groupValue: _useCurrentLocation,
                                          onChanged: (value) {
                                            setState(() {
                                              _useCurrentLocation = false;
                                            });
                                          },
                                          activeColor: DjayeColors.primary,
                                        ),
                                        Text('Choisir une autre ville'),
                                      ],
                                    ),
                                  ),
                                  
                                  
                                  if (!_useCurrentLocation)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 32.0, top: 8.0),
                                      child: TextFormField(
                                        controller: _locationController,
                                        decoration: InputDecoration(
                                          labelText: 'Ville',
                                          hintText: 'Ex: Cotonou',
                                          filled: true,
                                          fillColor: isDarkMode 
                                              ? Colors.black12 
                                              : Colors.white.withOpacity(0.7),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                        validator: (value) {
                                          if (!_useCurrentLocation && (value == null || value.isEmpty)) {
                                            return 'Veuillez entrer une ville';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            
                            SizedBox(height: 24),
                            
                            
                            Text(
                              "Moment de la journée",
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            
                            SizedBox(height: 12),
                            
                            GlassmorphicContainer(
                              blur: 10,
                              opacity: 0.1,
                              borderRadius: 12,
                              padding: EdgeInsets.all(16),
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: _timeOptions.map((time) {
                                  final isSelected = _selectedTime == time;
                                  return InkWell(
                                    onTap: () {
                                      setState(() {
                                        _selectedTime = time;
                                      });
                                    },
                                    child: Container(
                                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: isSelected 
                                            ? DjayeColors.primary.withOpacity(0.2) 
                                            : isDarkMode ? Colors.black12 : Colors.white.withOpacity(0.5),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isSelected 
                                              ? DjayeColors.primary 
                                              : Colors.transparent,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _getTimeIcon(time),
                                            color: isSelected ? DjayeColors.primary : Colors.grey,
                                            size: 18,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            time,
                                            style: TextStyle(
                                              color: isSelected 
                                                  ? DjayeColors.primary 
                                                  : Theme.of(context).textTheme.bodyMedium?.color,
                                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            
                            SizedBox(height: 24),
                            
                            
                            Text(
                              "Types d'activités",
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            
                            SizedBox(height: 12),
                            
                            GlassmorphicContainer(
                              blur: 10,
                              opacity: 0.1,
                              borderRadius: 12,
                              padding: EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Sélectionnez les types d'activités qui vous intéressent",
                                    style: TextStyle(
                                      color: Theme.of(context).textTheme.bodySmall?.color,
                                    ),
                                  ),
                                  
                                  SizedBox(height: 16),
                                  
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: _activityOptions.map((activity) {
                                      final isSelected = _selectedActivities.contains(activity);
                                      return InkWell(
                                        onTap: () {
                                          setState(() {
                                            if (isSelected) {
                                              _selectedActivities.remove(activity);
                                            } else {
                                              _selectedActivities.add(activity);
                                            }
                                          });
                                        },
                                        child: Container(
                                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: isSelected 
                                                ? DjayeColors.secondary.withOpacity(0.2) 
                                                : isDarkMode ? Colors.black12 : Colors.white.withOpacity(0.5),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                              color: isSelected 
                                                  ? DjayeColors.secondary 
                                                  : Colors.transparent,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                _getActivityIcon(activity),
                                                color: isSelected ? DjayeColors.secondary : Colors.grey,
                                                size: 18,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                activity,
                                                style: TextStyle(
                                                  color: isSelected 
                                                      ? DjayeColors.secondary 
                                                      : Theme.of(context).textTheme.bodyMedium?.color,
                                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                            
                            SizedBox(height: 40),
                            
                            
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _isSearching ? null : _performSearch,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: DjayeColors.primary,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: DjayeColors.primary.withOpacity(0.6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                child: _isSearching
                                    ? SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.search),
                                          SizedBox(width: 8),
                                          Text(
                                            'Rechercher',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            
                            SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getTimeIcon(String time) {
    switch (time) {
      case 'Matin':
        return Icons.wb_sunny_outlined;
      case 'Après-midi':
        return Icons.wb_sunny;
      case 'Soirée':
        return Icons.nightlight_round;
      case 'Journée entière':
        return Icons.today;
      default:
        return Icons.access_time;
    }
  }

  IconData _getActivityIcon(String activity) {
    switch (activity) {
      case 'Restauration':
        return Icons.restaurant;
      case 'Shopping':
        return Icons.shopping_bag;
      case 'Culture':
        return Icons.museum;
      case 'Nature':
        return Icons.nature;
      case 'Bien-être':
        return Icons.spa;
      case 'Sport':
        return Icons.sports;
      case 'Divertissement':
        return Icons.movie;
      case 'Événement':
        return Icons.event;
      default:
        return Icons.category;
    }
  }
}

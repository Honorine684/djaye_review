import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:djaye/pages/parcours/parcours_screen.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class ParcoursCreationPage extends StatefulWidget {
  final String? initialQuery;

  const ParcoursCreationPage({
    super.key, 
    this.initialQuery,
  });

  @override
  _ParcoursCreationPageState createState() => _ParcoursCreationPageState();
}

class _ParcoursCreationPageState extends State<ParcoursCreationPage> with SingleTickerProviderStateMixin {
  final TextEditingController _promptController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _isLoading = false;
  bool _showPromptField = true;
  String _currentMood = '';
  double _budget = 5000;
  String _selectedCity = 'Cotonou';
  late AnimationController _animationController;
  
  List<String> villes = [
    'Cotonou',
    'Porto-Novo',
    'Abomey-Calavi',
    'Parakou',
    'Djougou',
    'Bohicon',
    'Natitingou',
    'Ouidah',
    'Lokossa',
    'Abomey'
  ];
  
  List<String> categoriesActivites = [
    'Restaurant',
    'Plage',
    'Musée',
    'Shopping',
    'Nature',
    'Sport',
    'Détente',
    'Culture',
    'Musique',
    'Balade'
  ];
  
  Map<String, bool> selectedCategories = {};
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _animationController.forward();
    
    _initSpeech();
    _loadCurrentMood();
    _initCategories();
    
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _promptController.text = widget.initialQuery!;
      
      
      _analyzeInitialQuery();
    }
  }
  
  void _analyzeInitialQuery() {
    
    String query = _promptController.text.toLowerCase();
    
    
    RegExp budgetRegex = RegExp(r'(\d+)\s*(fcfa|francs|f)');
    var budgetMatch = budgetRegex.firstMatch(query);
    if (budgetMatch != null) {
      int amount = int.tryParse(budgetMatch.group(1) ?? "") ?? 0;
      if (amount > 0) {
        setState(() {
          _budget = amount.toDouble();
        });
      }
    }
    
    
    for (var ville in villes) {
      if (query.contains(ville.toLowerCase())) {
        setState(() {
          _selectedCity = ville;
        });
        break;
      }
    }
    
    
    for (var categorie in categoriesActivites) {
      if (query.contains(categorie.toLowerCase())) {
        setState(() {
          selectedCategories[categorie] = true;
        });
      }
    }
  }
  
  @override
  void dispose() {
    _promptController.dispose();
    _animationController.dispose();
    super.dispose();
  }
  
  void _initCategories() {
    for (var category in categoriesActivites) {
      selectedCategories[category] = false;
    }
  }
  
  Future<void> _initSpeech() async {
    await _speech.initialize(
      onError: (error) => print('Erreur de reconnaissance vocale: $error'),
      onStatus: (status) {
        if (status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );
  }
  
  Future<void> _loadCurrentMood() async {
    final mood = await MoodService.getCurrentMood();
    if (mounted && mood != null) {
      setState(() {
        _currentMood = mood;
      });
    }
  }
  
  Future<void> _listen() async {
    if (!_speech.isAvailable) {
      await _initSpeech();
    }
    
    if (_speech.isAvailable) {
      if (!_isListening) {
        setState(() {
          _isListening = true;
          _promptController.text = '';
        });
        
        await _speech.listen(
          onResult: (result) {
            setState(() {
              _promptController.text = result.recognizedWords;
            });
          },
          localeId: 'fr_FR',
        );
      } else {
        setState(() => _isListening = false);
        _speech.stop();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('La reconnaissance vocale n\'est pas disponible')),
      );
    }
  }
  
  void _genererParcours() async {
    if (_promptController.text.isEmpty && selectedCategories.values.every((selected) => !selected)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez entrer une demande ou sélectionner des catégories')),
      );
      return;
    }
    
    setState(() {
      _isLoading = true;
      _showPromptField = false;
    });
    
    
    await Future.delayed(Duration(seconds: 3));
    
    
    final parcours = ParcoursService().getParcoursExemples()[0];
    
    setState(() {
      _isLoading = false;
    });
    
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ParcoursScreen(parcours: parcours),
        ),
      ).then((_) {
        setState(() {
          _showPromptField = true;
        });
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              DjayeColors.primary,
              DjayeColors.secondary,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: _isLoading ? _buildLoadingState() : _buildContentArea(),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildAppBar() {
    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset(0, -1),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      )),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(
              child: Text(
                'Créer un parcours',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              icon: Icon(Icons.info_outline, color: Colors.white),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Aide sur la création de parcours')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildContentArea() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(0, -0.5),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: _animationController,
                  curve: Curves.easeOutQuad,
                )),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dites-nous ce que vous souhaitez vivre',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Décrivez vos envies, votre budget et nous vous proposerons des parcours adaptés',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 12),
                      
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: DjayeColors.lightBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: DjayeColors.primary.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.lightbulb_outline,
                              color: DjayeColors.primary,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Par exemple: "J\'ai 5000 FCFA pour bien manger et sortir un peu à Cotonou"',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              
              if (_showPromptField)
                FadeTransition(
                  opacity: _animationController,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset(0, 0.5),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: _animationController,
                      curve: Curves.easeOutQuad,
                    )),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  spreadRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _promptController,
                                    decoration: InputDecoration(
                                      hintText: 'Décrivez votre journée idéale...',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(20),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 16,
                                      ),
                                    ),
                                    style: TextStyle(color: DjayeColors.darkText),
                                    maxLines: 3,
                                    minLines: 1,
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    _isListening ? Icons.mic : Icons.mic_none,
                                    color: _isListening ? DjayeColors.primary : Colors.grey,
                                  ),
                                  onPressed: _listen,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              
              
              FadeTransition(
                opacity: _animationController,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      
                      _buildSectionTitle(
                        icon: Icons.account_balance_wallet,
                        title: 'Budget',
                      ),
                      Slider(
                        value: _budget,
                        min: 1000,
                        max: 50000,
                        divisions: 49,
                        activeColor: DjayeColors.primary,
                        inactiveColor: DjayeColors.primary.withOpacity(0.2),
                        label: '${_budget.toStringAsFixed(0)} FCFA',
                        onChanged: (value) {
                          setState(() {
                            _budget = value;
                          });
                        },
                      ),
                      Center(
                        child: Text(
                          '${_budget.toStringAsFixed(0)} FCFA',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: DjayeColors.primary,
                          ),
                        ),
                      ),
                      SizedBox(height: 20),
                      
                      
                      _buildSectionTitle(
                        icon: Icons.location_city,
                        title: 'Ville',
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey.shade300,
                            width: 1,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCity,
                            isExpanded: true,
                            icon: Icon(Icons.arrow_drop_down, color: DjayeColors.primary),
                            style: TextStyle(color: DjayeColors.darkText),
                            items: villes.map((String ville) {
                              return DropdownMenuItem<String>(
                                value: ville,
                                child: Text(ville),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              if (newValue != null) {
                                setState(() {
                                  _selectedCity = newValue;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      SizedBox(height: 20),
                      
                      
                      _buildSectionTitle(
                        icon: Icons.category,
                        title: 'Activités souhaitées',
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: categoriesActivites.map((categorie) {
                          final isSelected = selectedCategories[categorie] ?? false;
                          return FilterChip(
                            label: Text(categorie),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                selectedCategories[categorie] = selected;
                              });
                            },
                            labelStyle: TextStyle(color: (isSelected && isDarkMode)? DjayeColors.lightText : DjayeColors.darkText),
                            selectedColor: DjayeColors.primary.withOpacity(0.2),
                            checkmarkColor: DjayeColors.primary,
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected ? DjayeColors.primary : Colors.grey.shade300,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      SizedBox(height: 30),
                      
                      
                      Center(
                        child: ElevatedButton(
                          onPressed: _genererParcours,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DjayeColors.primary,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome),
                              SizedBox(width: 8),
                              Text(
                                'Générer mon parcours',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().slideY(
      begin: 0.2,
      end: 0,
      delay: 200.ms,
      duration: 600.ms,
      curve: Curves.easeOutQuint
    );
  }
  
  Widget _buildSectionTitle({required IconData icon, required String title}) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: DjayeColors.primary,
          ),
          SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDarkMode? DjayeColors.lightText : DjayeColors.darkText,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildLoadingState() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.network(
              'https://assets5.lottiefiles.com/packages/lf20_t9gkkhz4.json',
              width: 200,
              height: 200,
            ),
            SizedBox(height: 24),
            Text(
              'Nous créons votre parcours...',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12),
            SizedBox(
              width: 300,
              child: Text(
                'Notre assistant analyse vos préférences pour vous proposer le meilleur parcours possible',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
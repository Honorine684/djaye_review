import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/components/date_time_picker.dart';
import 'package:djaye_plus/components/location_picker.dart';
import 'package:djaye_plus/components/photo_upload.dart';
import 'package:djaye_plus/components/tag_selection.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';
import 'package:djaye_plus/providers/theme_provider.dart';

class EditEvent extends StatefulWidget {
  final String eventId;
  const EditEvent({super.key, required this.eventId});

  @override
  State<EditEvent> createState() => _EditEventState();
}

class _EditEventState extends State<EditEvent> with SingleTickerProviderStateMixin {
  final GlobalKey<PhotoUploadState> _photoUploadKey = GlobalKey();
  final PageController _pageController = PageController();
  
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final EventService _eventService = EventService();
  
  bool _isUploading = false;
  int _currentPage = 0;
  final int _totalPages = 4;
  AnimationController? _animationController;
  Animation<double>? _nextButtonAnimation;
  
  final _formPageKeys = List.generate(4, (_) => GlobalKey<FormState>());
  final _nomController = TextEditingController();
  final _descriptionController = TextEditingController();
  List<String> _facilities = [];
  Map<String, dynamic> _locationData = {};
  final _prixEntreeController = TextEditingController();
  DateTime _dateDebut = DateTime.now().add(Duration(days: 1));
  DateTime _dateFin = DateTime.now().add(Duration(days: 1, hours: 3));
    List<String> _selectedTags = [];
  List<String> _initialVideos = [];

  
  List<String> facilitiesOptions = [
    'Parking',
    'Wifi',
    'Restauration',
    'Accessibilité PMR',
    'Toilettes',
    'Service de navette',
    'Espace enfants',
    'Vestiaire'
  ];
  List<String> _initialImageUrls = [];
  int? _initialCoverIndex;
  List<Categorie> categories = [];
  Categorie? selectedCategory;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: Duration(milliseconds: 400),
      vsync: this,
    );

    _nextButtonAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
        CurvedAnimation(
            parent: _animationController!, curve: Curves.easeInOut));

    _animationController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationController!.reverse();
      }
    });

    _animationController!.repeat(reverse: true);

    loadCategories().then((_) {
      _loadEventData();
    });
  }

  Future<void> loadCategories() async {
    try {
      final snapshot = await _eventService.getCategorieEvent().first;
      
      setState(() {
        categories = snapshot.docs.map((doc) {
          return Categorie(
            idCategorie: doc.id,
            nom: doc.get('nom') ?? 'Nom inconnu',
          );
        }).toList();
        
        if (selectedCategory != null && !categories.any((c) => c.idCategorie == selectedCategory!.idCategorie)) {
          selectedCategory = null;
        }
      });
    } catch (e) {
      debugPrint('Erreur chargement catégories: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement des catégories'))
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController!.dispose();
    _nomController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      if (_formPageKeys[_currentPage].currentState!.validate()) {
        _pageController.nextPage(
          duration: Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic,
        );
      }
    } else {
      _submitForm();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    }
  }

Future<void> _loadEventData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('evenements')
          .doc(widget.eventId)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;

        print(
            "Données chargées depuis Firestore: ${data.toString().substring(0, min(100, data.toString().length))}...");

        setState(() {
          _nomController.text = data['nom'] ?? '';
          _descriptionController.text = data['description'] ?? '';
          _prixEntreeController.text = (data['prixEntree'] as num?)?.toString() ?? '0.0';
          _dateDebut = ((data['dateDebut'] as Timestamp?)?.toDate() ?? 
              DateTime.now().add(Duration(days: 1, hours: 3)));
          _dateFin = (data['dateFin'] as Timestamp?)?.toDate() ?? 
              DateTime.now().add(Duration(days: 1, hours: 3));
          _selectedTags = List<String>.from(data['tags'] ?? []);
          _facilities = List<String>.from(data['equipements'] ?? []);
          _locationData = {
            'lieuId': data['lieuId'] ?? '',
            'lieuNom': data['lieuNom'] ?? '',
            'latitude': (data['latitude'] as num?)?.toDouble() ?? 0.0,
            'longitude': (data['longitude'] as num?)?.toDouble() ?? 0.0,
            'adresse': data['adresse'] ?? '',
            'ville': data['ville'] ?? '',
          };
          print("Données de lieu chargées: ${_locationData['lieuNom']} (${_locationData['adresse']})");

          _initialImageUrls = List<String>.from(data['images'] ?? []);
          _initialVideos = List<String>.from(data['videos'] ?? []);

          
          _initialCoverIndex = data['coverImageIndex'] as int?;
          
          if (data['photoCouverture'] != null) {
            String photoCouverture = data['photoCouverture'];
            int index = _initialImageUrls.indexOf(photoCouverture);
            if (index >= 0) {
              _initialCoverIndex = index;
            }
          }
          
          print(
              "${_initialImageUrls.length} images initiales chargées, coverIndex: $_initialCoverIndex");
          String? idCategorie = data['categorieId'];
          print("ID Catégorie chargée: $idCategorie");
          if (idCategorie != null && categories.isNotEmpty) {
            selectedCategory = categories.firstWhere(
                (c) => c.idCategorie == idCategorie,
                orElse: () => categories.first);
            print(
                "Catégorie sélectionnée: ${selectedCategory?.nom ?? 'Aucune'}");
          }
        });
      } else {
        print("Document non trouvé pour l'ID: ${widget.eventId}");
      }
    } catch (e) {
      print("Erreur lors du chargement: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement: $e')),
      );
    }
  }

void _submitForm() async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    
    if (currentUser == null) {
      print("Aucun utilisateur connecté");
      return;
    }

    print("Début de la mise à jour du lieu");
    print("Tentative de chargement du document avec ID: ${widget.eventId}");

    if (_isUploading) {
      print("Mise à jour déjà en cours, sortie anticipée");
      return;
    }

    if (_currentPage < 3 &&
        (_formPageKeys[_currentPage].currentState == null ||
            !_formPageKeys[_currentPage].currentState!.validate())) {
      print("Validation du formulaire échouée ou état null");
      return;
    }

    print("Formulaire validé avec succès");
    setState(() => _isUploading = true);

    try {
      print("Vérification des données obligatoires");
      final photoState = _photoUploadKey.currentState;

      print("Vérification de la catégorie sélectionnée");
      if (selectedCategory == null) {
        throw Exception("Veuillez sélectionner une catégorie");
      }
      List<String> videoUrls = photoState?.allVideoUrls ?? []; 
      List<String> imageUrls = photoState?.allImageUrls ?? [];
      int? coverImageIndex = photoState?.coverImageIndex;

   if (photoState != null && photoState.selectedVideos.isNotEmpty) {
      print("Nouvelles vidéos détectées, téléchargement en cours...");
      final newVideoUrls = await StorageService().uploadVideos(photoState.selectedVideos);
      videoUrls.addAll(newVideoUrls);
      print("${newVideoUrls.length} nouvelles vidéos téléchargées");
    }
      if (photoState != null && photoState.selectedImages.isNotEmpty) {
        print("Nouvelles images détectées, téléchargement en cours...");
        final newImageUrls =
            await StorageService().uploadImages(photoState.selectedImages);

        imageUrls.addAll(newImageUrls);

        if (coverImageIndex! >= photoState.allImageUrls.length) {
          coverImageIndex = photoState.allImageUrls.length +
              (photoState.coverImageIndex! - photoState.allImageUrls.length);
        // ignore: unnecessary_null_comparison
        } else if (coverImageIndex == null && imageUrls.isNotEmpty) {
          coverImageIndex = 0;
        }

        print("${newImageUrls.length} nouvelles images téléchargées");
      }
      
      print("Vérification des données de localisation");
      if (_locationData.isEmpty) {
        throw Exception("Veuillez sélectionner une localisation");
      }

      String? photoCouverture;
      if (imageUrls.isNotEmpty && coverImageIndex != null && coverImageIndex < imageUrls.length) {
        photoCouverture = imageUrls[coverImageIndex];
        print("Image de couverture définie: $photoCouverture");
      }

      print("Préparation des données de mise à jour");
      final updateData = {
        'nom': _nomController.text,
        'description': _descriptionController.text,
        'categorieId': selectedCategory!.idCategorie,
        'categorieNom': selectedCategory!.nom,
        'adresse': _locationData['adresse'],
        'ville': _locationData['ville'],
        'lieuNom': _locationData['lieuNom'],
        'lieuId': _locationData['lieuId'],
        'latitude': _locationData['latitude'] ?? 0.0,
        'longitude': _locationData['longitude'] ?? 0.0,
        'prixEntree': double.tryParse(_prixEntreeController.text) ?? 0.0,
        'equipements': _facilities,
        'updatedAt': FieldValue.serverTimestamp(),
        'images': imageUrls,
        'videos': videoUrls,
        'tags': _selectedTags,
        'photoCouverture': photoCouverture, 
      };

      print("Mise à jour de l'evenement dans Firestore");
      await FirebaseFirestore.instance
          .collection('evenements')
          .doc(widget.eventId)
          .update(updateData);
      print("Tentative de chargement du document avec ID: ${widget.eventId}");

      print("Evenement mis à jour avec succès");
      await ActivityService().addActivity(
        elementId: widget.eventId,
        elementName: _nomController.text,
        actionType: 'update',
        elementType: 'evenement',
        userId: currentUser.uid,
      );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Evenement mis à jour avec succès!'),
        backgroundColor: Colors.green,
      ));

      Navigator.pop(context, true);
    } catch (e) {
      print("Erreur lors de la mise à jour: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Erreur: ${e.toString()}'),
        backgroundColor: Colors.red,
      ));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final theme = themeProvider.getTheme();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          'Modifier un événement',
          style: theme.appBarTheme.titleTextStyle,
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: theme.iconTheme.color),
          onPressed: () {
            if (_currentPage == 0) {
              Navigator.pop(context);
            } else {
              _previousPage();
            }
          },
        ),
      ),
      body: _isUploading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    color: theme.colorScheme.primary,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Modification de l\'événement en cours...',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStepLabel('Informations', 0, theme),
                            _buildStepLabel('Date & Lieu', 1, theme),
                            _buildStepLabel('Détails', 2, theme),
                            _buildStepLabel('Photos', 3, theme),
                          ],
                        ),
                        SizedBox(height: 8),
                        SizedBox(
                          height: 6,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: (_currentPage + 1) / _totalPages,
                              backgroundColor: isDarkMode ? Colors.grey[800] : Colors.grey[300],
                              valueColor: AlwaysStoppedAnimation<Color>(
                                theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: NeverScrollableScrollPhysics(),
                    onPageChanged: (int page) {
                      setState(() {
                        _currentPage = page;
                      });
                    },
                    children: [
                      _buildInfosBaseForm(theme),
                      _buildDateLocationForm(),
                      _buildDetailsForm(theme),
                      _buildPhotosForm(theme),
                    ],
                  ),
                ),

                Container(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        spreadRadius: 1,
                        blurRadius: 10,
                        offset: Offset(0, -3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _currentPage > 0
                          ? TextButton.icon(
                              icon: Icon(Icons.arrow_back),
                              label: Text('Retour'),
                              onPressed: _previousPage,
                              style: TextButton.styleFrom(
                                foregroundColor: theme.colorScheme.onSurface.withOpacity(0.7),
                                padding: EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                              ),
                            )
                          : SizedBox(width: 100),

                      ScaleTransition(
                        scale: _nextButtonAnimation!,
                        child: ElevatedButton(
                          onPressed: _nextPage,
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: theme.colorScheme.primary,
                            padding:
                                EdgeInsets.symmetric(vertical: 12, horizontal: 32),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(50),
                            ),
                            elevation: 3,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _currentPage == _totalPages - 1
                                    ? 'Terminer'
                                    : 'Suivant',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                _currentPage == _totalPages - 1
                                    ? Icons.check_circle
                                    : Icons.arrow_forward,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStepLabel(String label, int step, ThemeData theme) {
    bool isActive = _currentPage >= step;
    bool isCurrent = _currentPage == step;

    return Column(
      children: [
        AnimatedContainer(
          duration: Duration(milliseconds: 300),
          height: 30,
          width: 30,
          decoration: BoxDecoration(
            color: isCurrent
                ? theme.colorScheme.primary
                : isActive
                    ? theme.colorScheme.primary.withOpacity(0.7)
                    : theme.dividerTheme.color,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: isCurrent
                ? Icon(Icons.edit, color: Colors.white, size: 16)
                : isActive
                    ? Icon(Icons.check, color: Colors.white, size: 16)
                    : Text(
                        (step + 1).toString(),
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: isCurrent
                ? theme.colorScheme.primary
                : isActive
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurface.withOpacity(0.5),
            fontSize: 12,
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildInfosBaseForm(ThemeData theme) {
    return AnimatedCard(
      child: Form(
        key: _formPageKeys[0],
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            Text(
              'Informations de base',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Parlez-nous de cet événement',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
            SizedBox(height: 24),

            TextFormField(
              controller: _nomController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Nom de l\'événement',
                hintText: 'ex: Festival de musique',
                prefixIcon: Icon(Icons.event, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerTheme.color!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                labelStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4)),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Veuillez entrer un nom';
                }
                return null;
              },
            ),
            SizedBox(height: 20),

            TextFormField(
              controller: _descriptionController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Décrivez cet événement',
                prefixIcon: Icon(Icons.description, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerTheme.color!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                labelStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4)),
              ),
              maxLines: 5,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Veuillez entrer une description';
                }
                return null;
              },
            ),
            SizedBox(height: 20),

            DropdownButtonFormField<Categorie>(
              dropdownColor: theme.cardTheme.color,
              decoration: InputDecoration(
                labelText: 'Catégorie',
                hintText: 'Sélectionnez une catégorie',
                prefixIcon: Icon(Icons.category, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerTheme.color!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerTheme.color!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                labelStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4)),
              ),
              value: selectedCategory,
              validator: (value) => value == null ? 'Ce champ est obligatoire' : null,
              items: [
                DropdownMenuItem<Categorie>(
                  value: null,
                  child: Text('Sélectionnez une catégorie', 
                      style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4))),
                ),
                ...categories.map((categorie) {
                  return DropdownMenuItem<Categorie>(
                    value: categorie,
                    child: Text(categorie.nom, 
                        style: TextStyle(color: theme.colorScheme.onSurface)),
                  );
                }),
              ],
              onChanged: (Categorie? newValue) {
                setState(() => selectedCategory = newValue);
              },
            ),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDateLocationForm() {
    return AnimatedCard(
      child: Form(
        key: _formPageKeys[1], 
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            Text(
              'Date et lieu',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Quand et où se déroulera l\'événement ?',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            SizedBox(height: 24),

            DateTimePicker(
              labelText: 'Date et heure de début',
              icon: Icons.calendar_today,
              initialDateTime: _dateDebut,
              onDateTimeChanged: (dateTime) {
                setState(() {
                  _dateDebut = dateTime;
                  if (_dateFin.isBefore(_dateDebut)) {
                    _dateFin = _dateDebut.add(Duration(hours: 3));
                  }
                });
              },
            ),
            SizedBox(height: 20),

            DateTimePicker(
              labelText: 'Date et heure de fin',
              icon: Icons.calendar_today,
              initialDateTime: _dateFin,
              onDateTimeChanged: (dateTime) {
                setState(() {
                  _dateFin = dateTime;
                });
              },
            ),
            SizedBox(height: 20),

            LocationPicker(
              onLocationSelected: (locationData) {
                setState(() {
                  _locationData = locationData;
                });
              },
              initialLocation: _locationData.isNotEmpty ? _locationData : null,
            ),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsForm(ThemeData theme) {
    return AnimatedCard(
      child: Form(
        key: _formPageKeys[2],
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            Text(
              'Détails de l\'événement',
              style: TextStyle(
                fontSize: 22, 
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Informations complémentaires sur l\'événement',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6), 
                fontSize: 14,
              ),
            ),
            SizedBox(height: 24),

           TextFormField(
              controller: _prixEntreeController,
              keyboardType: TextInputType.number,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Prix(Si pas ticket)',
              
              
                prefixIcon: Icon(Icons.money, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerTheme.color!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                labelStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4),fontSize: 12),
              ),
              
            ),
            SizedBox(height: 20),

            Text('Services disponibles', 
                style: TextStyle(
                  fontWeight: FontWeight.bold, 
                  fontSize: 16,
                  color: theme.colorScheme.onSurface,
                )),
            SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: facilitiesOptions.map((facility) {
                final isSelected = _facilities.contains(facility);
                return FilterChip(
                  label: Text(facility, 
                      style: TextStyle(
                        color: isSelected 
                            ? theme.colorScheme.primary 
                            : theme.colorScheme.onSurface,
                      )),
                  selected: isSelected,
                  onSelected: (selected) => setState(() {
                    selected ? _facilities.add(facility) : _facilities.remove(facility);
                  }),
                  selectedColor: theme.colorScheme.primary.withOpacity(0.2),
                  checkmarkColor: theme.colorScheme.primary,
                  backgroundColor: theme.cardTheme.color,
                  avatar: isSelected ? Icon(Icons.check, size: 16) : null,
                );
              }).toList(),
            ),
             SizedBox(height: 20),
              Text('Tags du lieu', 
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                )),
            SizedBox(height: 12),
            TagSelectionWidget(
  initialSelectedTags: _selectedTags,
  onTagsChanged: (newTags) {
    setState(() {
      _selectedTags = newTags;
    });
  },
  isEditMode: true,
)
          ],
        ),
      ),
    );
  }

  Widget _buildPhotosForm(ThemeData theme) {
    return AnimatedCard(
      child: Form(
          key: _formPageKeys[3],
          child: PhotoUpload(
  key: _photoUploadKey,
  initialImageUrls: _initialImageUrls,
  initialVideoUrls: _initialVideos, 
  initialCoverIndex: _initialCoverIndex,
  onMediaChanged: (images, videos, coverIndex) {
    setState(() {
    });
  },
  isEditMode: true,
)),
    );
  }
}

class AnimatedCard extends StatelessWidget {
  final Widget child;

  const AnimatedCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    
    return TweenAnimationBuilder(
      duration: Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (context, double value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Card(
        elevation: 0,
        color: Theme.of(context).cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}
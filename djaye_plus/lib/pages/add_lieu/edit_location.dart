import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/components/phone_number_format.dart';
import 'package:djaye_plus/components/photo_upload.dart';
import 'package:djaye_plus/components/pick_availableHours.dart';
import 'package:djaye_plus/components/pick_maps.dart';
import 'package:djaye_plus/components/tag_selection.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye_plus/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class EditLocationScreen extends StatefulWidget {
  final String locationId;
  const EditLocationScreen({super.key, required this.locationId});

  @override
  State<EditLocationScreen> createState() {
    return EditLocationScreenState();
  }
}

class EditLocationScreenState extends State<EditLocationScreen>
    with SingleTickerProviderStateMixin {
  List<String> _initialImageUrls = [];
  List<String> _initialVideos = [];

  int? _initialCoverIndex;
  final GlobalKey<PhotoUploadState> _photoUploadKey = GlobalKey();
  final PageController _pageController = PageController();
  bool _isUploading = false;
  int _currentPage = 0;
  final int _totalPages = 4;
  AnimationController? _animationController;
  Animation<double>? _nextButtonAnimation;
  final _formPageKeys = List.generate(4, (_) => GlobalKey<FormState>());
  final _nomController = TextEditingController();
  final _descriptionController = TextEditingController();
  final hoursController = TextEditingController();
  final _adresseController = TextEditingController();
  final _villeController = TextEditingController();
  final _telephoneController = TextEditingController();

  List<String> _facilities = [];
  Map<String, dynamic> locationData = {};
  late HoursManager? _currentHoursManager;
  final _prixEntreeController = TextEditingController();

  List<String> _selectedTags = [];

  List<String> facilitiesOptions = [
    'Parking',
    'Wifi',
    'Restauration',
    'Accessibilité PMR',
    'Toilettes',
    'Guide touristique',
    'Aire de jeux',
    'Climatisation'
  ];
  final double _prixEntree = 0;
  List<Categorie> categories = [];
  Categorie? selectedCategory;

  Future<void> loadCategories() async {
    try {
      final snapshot = await PlaceService().getCategoriePlace().first;

      setState(() {
        categories = snapshot.docs.map((doc) {
          return Categorie(
            idCategorie: doc.id,
            nom: doc.get('nom') ?? 'Nom inconnu',
          );
        }).toList();

        if (selectedCategory != null &&
            !categories
                .any((c) => c.idCategorie == selectedCategory!.idCategorie)) {
          selectedCategory = null;
        }
      });
    } catch (e) {
      debugPrint('Erreur chargement catégories: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement des catégories')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _currentHoursManager = HoursManager();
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
      _loadLocationData();
    });
  }

  Future<void> _loadLocationData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('lieux')
          .doc(widget.locationId)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;

        print(
            "Données chargées depuis Firestore: ${data.toString().substring(0, min(100, data.toString().length))}...");

        setState(() {
          _nomController.text = data['nom'] ?? '';
          _descriptionController.text = data['description'] ?? '';
          _adresseController.text = data['adresse'] ?? '';
          _villeController.text = data['ville'] ?? '';
          _telephoneController.text = data['numeroTelephone'] ?? '';
          _prixEntreeController.text =
              (data['prixEntree'] as num?)?.toString() ?? '0.0';

          _facilities = List<String>.from(data['equipements'] ?? []);
          _selectedTags = List<String>.from(data['tags'] ?? []);
          _initialImageUrls = List<String>.from(data['images'] ?? []);
           _initialVideos = List<String>.from(data['videos'] ?? []);


          // Récupération de l'image de couverture - vérifier les deux champs possibles
          _initialCoverIndex = data['coverImageIndex'] as int?;

          // Si photoCouverture existe, il a priorité sur coverImageIndex
          if (data['photoCouverture'] != null) {
            String photoCouverture = data['photoCouverture'];
            // Rechercher l'index de cette photo dans la liste des images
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

          locationData = {
            'latitude': data['latitude'],
            'longitude': data['longitude'],
            'adresse': data['adresse'],
            'ville': data['ville'],
          };

          String? horaires = data['heureOuverture'];
          print("Horaires chargés: $horaires");
          if (horaires != null) {
            _currentHoursManager = _parseHoursManager(horaires);
            print(
                "Horaires après parsing: ${_currentHoursManager?.getFormattedSchedule(context)}");
          }
        });
      } else {
        print("Document non trouvé pour l'ID: ${widget.locationId}");
      }
    } catch (e) {
      print("Erreur lors du chargement: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement: $e')),
      );
    }
  }

  HoursManager _parseHoursManager(String horairesString) {
    final manager = HoursManager();

    if (horairesString.isEmpty || horairesString == 'Aucun horaire défini') {
      return manager;
    }

    try {
      List<String> jourEntries = horairesString.split(' | ');

      for (String jourEntry in jourEntries) {
        List<String> parts = jourEntry.split(': ');
        if (parts.length == 2) {
          String nomJour = parts[0];
          String horaires = parts[1];

          if (manager.schedules.containsKey(nomJour)) {
            manager.schedules[nomJour]!.isOpen = true;

            manager.schedules[nomJour]!.slots.clear();

            List<String> creneaux = horaires.split(', ');
            for (String creneau in creneaux) {
              List<String> heures = creneau.split('-');
              if (heures.length == 2) {
                TimeOfDay start = _parseTimeOfDay(heures[0]);
                TimeOfDay end = _parseTimeOfDay(heures[1]);

                manager.schedules[nomJour]!
                    .addSlot(TimeSlot(start: start, end: end));
              }
            }
          }
        }
      }
    } catch (e) {
      print('Erreur lors du parsing des horaires: $e');
    }

    return manager;
  }

  TimeOfDay _parseTimeOfDay(String timeString) {
    int hour = 0;
    int minute = 0;

    if (timeString.contains('h')) {
      List<String> parts = timeString.split('h');
      hour = int.tryParse(parts[0]) ?? 0;
      minute = int.tryParse(parts[1]) ?? 0;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController!.dispose();
    _nomController.dispose();
    _descriptionController.dispose();
    _adresseController.dispose();
    _villeController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      if (_currentPage == 3 ||
          _formPageKeys[_currentPage].currentState!.validate()) {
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

  void _submitForm() async {
    User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      print("Aucun utilisateur connecté");
      return;
    }

    print("Début de la mise à jour du lieu");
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

      print("Vérification des données de localisation");
      if (locationData.isEmpty) {
        throw Exception("Veuillez sélectionner une localisation");
      }

    List<String> imageUrls = photoState?.allImageUrls ?? [];
    List<String> videoUrls = photoState?.allVideoUrls ?? []; 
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
        } else if (coverImageIndex == null && imageUrls.isNotEmpty) {
          coverImageIndex = 0;
        }

        print("${newImageUrls.length} nouvelles images téléchargées");
      }

      print("Récupération des horaires");
      final formattedHours =
          _currentHoursManager?.getFormattedSchedule(context);
      if (formattedHours == 'Aucun horaire défini') {
        throw Exception("Veuillez définir au moins un horaire d'ouverture");
      }

      // Définir l'image de couverture
      String? photoCouverture;
      if (imageUrls.isNotEmpty &&
          coverImageIndex != null &&
          coverImageIndex < imageUrls.length) {
        photoCouverture = imageUrls[coverImageIndex];
        print("Image de couverture définie: $photoCouverture");
      }

      print("Préparation des données de mise à jour");
      final updateData = {
        'nom': _nomController.text,
        'description': _descriptionController.text,
        'categorieId': selectedCategory!.idCategorie,
        'categorieNom': selectedCategory!.nom,
        'adresse': _adresseController.text,
        'ville': _villeController.text,
        'latitude': locationData['latitude'] ?? 0.0,
        'longitude': locationData['longitude'] ?? 0.0,
        'prixEntree': _prixEntree,
        'equipements': _facilities,
        'tags': _selectedTags ?? [],
        'heureOuverture': formattedHours,
        'updatedAt': FieldValue.serverTimestamp(),
        'images': imageUrls,
        'videos': videoUrls,
        'coverImageIndex': coverImageIndex,
        'photoCouverture': photoCouverture,
      };

      print("Mise à jour du lieu dans Firestore");
      await PlaceService().updateLieu(widget.locationId, updateData);
      await ActivityService().addActivity(
        elementId: widget.locationId,
        elementName: _nomController.text,
        actionType: 'update',
        elementType: 'lieu',
        userId: currentUser.uid,
      );

      print("Lieu mis à jour avec succès");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Lieu mis à jour avec succès!'),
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
          'Modifier un lieu',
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
      body: Column(
        children: [
          // Indicateur de progression animé
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  // Étapes textuelles
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStepLabel('Informations', 0, theme),
                      _buildStepLabel('Localisation', 1, theme),
                      _buildStepLabel('Détails', 2, theme),
                      _buildStepLabel('Photos', 3, theme),
                    ],
                  ),
                  SizedBox(height: 8),
                  // Barre de progression
                  SizedBox(
                    height: 6,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: (_currentPage + 1) / _totalPages,
                        backgroundColor:
                            isDarkMode ? Colors.grey[800] : Colors.grey[300],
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

          // Conteneur principal du formulaire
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
                _buildLocalisationForm(theme),
                _buildDetailsForm(theme),
                _buildPhotosForm(theme),
              ],
            ),
          ),

          // Boutons de navigation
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
                // Bouton de retour
                _currentPage > 0
                    ? TextButton.icon(
                        icon: Icon(Icons.arrow_back),
                        label: Text('Retour'),
                        onPressed: _previousPage,
                        style: TextButton.styleFrom(
                          foregroundColor:
                              theme.colorScheme.onSurface.withOpacity(0.7),
                          padding: EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                      )
                    : SizedBox(width: 100),

                // Bouton suivant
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
                          color: Colors.white,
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
        // Indicateur d'étape (cercle)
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
        // Texte de l'étape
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
              'Parlez-nous de ce lieu de loisir au Bénin',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
            SizedBox(height: 24),

            // Nom du lieu
            TextFormField(
              controller: _nomController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Nom du lieu',
                hintText: 'ex: Plage de Fidjrossè',
                prefixIcon: Icon(Icons.place,
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerTheme.color!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                labelStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                hintStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.4)),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Veuillez entrer un nom';
                }
                return null;
              },
            ),
            SizedBox(height: 20),

            // Description
            TextFormField(
              controller: _descriptionController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Décrivez ce lieu',
                prefixIcon: Icon(Icons.description,
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerTheme.color!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                labelStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                hintStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.4)),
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

            // Catégorie
            DropdownButtonFormField<Categorie>(
              dropdownColor: theme.cardTheme.color,
              decoration: InputDecoration(
                labelText: 'Catégorie',
                hintText: 'Sélectionnez une catégorie',
                prefixIcon: Icon(Icons.category,
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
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
                  borderSide:
                      BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                labelStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                hintStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.4)),
              ),
              value: selectedCategory,
              validator: (value) =>
                  value == null ? 'Ce champ est obligatoire' : null,
              items: [
                DropdownMenuItem<Categorie>(
                  value: null,
                  child: Text('Sélectionnez une catégorie',
                      style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.4))),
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

  Widget _buildLocalisationForm(ThemeData theme) {
    return AnimatedCard(
      child: Form(
        key: _formPageKeys[1],
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            Text(
              'Localisation',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Où se trouve ce lieu de loisir ?',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
            SizedBox(height: 24),
            Container(
              height: 220,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: theme.colorScheme.primary.withOpacity(0.5)),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withOpacity(0.1),
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  )
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Container(
                        color: theme.colorScheme.surfaceContainerLow,
                        child: GridView.builder(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 8,
                          ),
                          itemCount: 64,
                          physics: NeverScrollableScrollPhysics(),
                          itemBuilder: (context, index) {
                            return Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: theme.colorScheme.outline
                                      .withOpacity(0.1),
                                  width: 0.5,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  // Contenu de la carte interactive
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.map,
                          size: 48,
                          color: const Color(0xFFE94D97),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Appuyez pour sélectionner un emplacement',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Choisissez l\'adresse sur la carte interactive',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        SizedBox(height: 20),
                        ElevatedButton.icon(
                          icon: Icon(Icons.touch_app,color: Colors.white,),
                          label: Text('Ouvrir la carte'),
                          onPressed: () {
                            showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (context) {
                                  return Pickmaps(
                                    initialData: locationData.isNotEmpty
                                        ? locationData
                                        : null,
                                    onDataChanged: (data) {
                                      setState(() {
                                        locationData = data;
                                        _adresseController.text =
                                            data['adresse'] ?? '';
                                        _villeController.text =
                                            data['ville'] ?? '';
                                      });
                                    },
                                  );
                                });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            padding: EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  /* Positioned(
                  bottom: 12,
                  right: 12,
                  child: OutlinedButton.icon(
                    icon: Icon(Icons.my_location, size: 16), 
                    label: Text('Ma position'),
                    onPressed: () {
                      // Logique pour utiliser la position actuelle
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      backgroundColor: theme.colorScheme.surface.withOpacity(0.8),
                      side: BorderSide(color: theme.colorScheme.primary),
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),*/
                ],
              ),
            ),
            SizedBox(height: 24),
            if (locationData.isNotEmpty) ...[
              AnimatedOpacity(
                opacity: locationData.isNotEmpty ? 1.0 : 0.0,
                duration: Duration(milliseconds: 500),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Emplacement sélectionné',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      controller: _adresseController,
                      style: TextStyle(color: theme.colorScheme.onSurface),
                      decoration: InputDecoration(
                        labelText: 'Adresse',
                        prefixIcon: Icon(Icons.location_on,
                            color:
                                theme.colorScheme.onSurface.withOpacity(0.6)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: theme.dividerTheme.color!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: theme.colorScheme.primary, width: 2),
                        ),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        labelStyle: TextStyle(
                            color:
                                theme.colorScheme.onSurface.withOpacity(0.6)),
                      ),
                      readOnly: true,
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _villeController,
                      style: TextStyle(color: theme.colorScheme.onSurface),
                      decoration: InputDecoration(
                        labelText: 'Ville',
                        prefixIcon: Icon(Icons.location_city,
                            color:
                                theme.colorScheme.onSurface.withOpacity(0.6)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: theme.dividerTheme.color!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: theme.colorScheme.primary, width: 2),
                        ),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        labelStyle: TextStyle(
                            color:
                                theme.colorScheme.onSurface.withOpacity(0.6)),
                      ),
                      readOnly: true,
                    ),
                  ],
                ),
              ),
            ],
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
              'Détails du lieu',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Partagez plus d\'informations sur ce lieu',
              style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                  fontSize: 14),
            ),
            SizedBox(height: 24),
             TextFormField(
              controller: _prixEntreeController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Prix minimum des services délivréés',
                prefixIcon: Icon(Icons.attach_money,
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                suffix: Text('FCFA',
                    style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.6))),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerTheme.color!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                labelStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.6)),
                hintStyle: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.4),
                    fontSize: 12),
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Veuillez entrer un prix';
                }
                if (double.tryParse(value) == null) {
                  return 'Veuillez entrer un nombre valide';
                }
                return null;
              },
            ),
            SizedBox(height: 20),
            buildPhoneField(theme),
            SizedBox(
              height: 20,
            ),
            Text(
              'Équipements disponibles',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 12),
            _buildFacilitiesChips(theme),
            SizedBox(height: 20),
            Pickavailablehours(
              initialHours: _currentHoursManager,
              onHoursChanged: (manager) {
                if (mounted) setState(() => _currentHoursManager = manager);
              },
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
            ),
            SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
  Widget buildPhoneField(ThemeData theme) {
    return TextFormField(
      controller: _telephoneController,
      style: TextStyle(color: theme.colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: 'Numéro de téléphone',
        prefixIcon: Icon(Icons.phone,
            color: theme.colorScheme.onSurface.withOpacity(0.6)),
        prefix: Text('+', style: TextStyle(color: theme.colorScheme.onSurface)),
        hintText: '229-97-12-34-56',
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.dividerTheme.color!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.error, width: 2),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle:
            TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
        hintStyle: TextStyle(
            color: theme.colorScheme.onSurface.withOpacity(0.4), fontSize: 12),
        helperText: 'Format: 229-97-12-34-56',
        helperStyle: TextStyle(
            color: theme.colorScheme.onSurface.withOpacity(0.6), fontSize: 12),
      ),
      keyboardType: TextInputType.phone,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(11),
        PhoneNumberFormatter(),
      ],
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Veuillez entrer un numéro de téléphone';
        }

        String cleanValue = value.replaceAll('-', '');

        RegExp regExp = RegExp(r'^229[0-9]{8}$');
        if (!regExp.hasMatch(cleanValue)) {
          return 'Format invalide. Exemple: 229-97-12-34-56';
        }

        return null;
      },
    );
  }
  Widget _buildFacilitiesChips(ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: facilitiesOptions.map((facility) {
        final isSelected = _facilities.contains(facility);
        return FilterChip(
          label: Text(facility,
              style: TextStyle(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface)),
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
    final theme = Theme.of(context);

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
        color: theme.cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/components/date_time_picker.dart';
import 'package:djaye_pro/components/location_picker.dart';
import 'package:djaye_pro/components/photo_upload.dart';
import 'package:djaye_pro/components/tag_selection.dart';
import 'package:djaye_pro/notifications/push_notification_methode.dart';
import 'package:djaye_pro/pages/dashboard_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:djaye_pro/providers/theme_provider.dart';

class AddEvent extends StatefulWidget {
  const AddEvent({super.key});

  @override
  State<AddEvent> createState() => _AddEventState();
}

class _AddEventState extends State<AddEvent> with SingleTickerProviderStateMixin {
  final GlobalKey<PhotoUploadState> _photoUploadKey = GlobalKey();
  final PageController _pageController = PageController();
  
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final EventService _eventService = EventService();

  bool _isUploading = false;
  int _currentPage = 0;
  final int _totalPages = 4;
  AnimationController? _animationController;
  Animation<double>? _nextButtonAnimation;
  List<String> _tags = [];

  List<File> _selectedImages = [];
  int? _coverImageIndex;
  
  final _formPageKeys = List.generate(4, (_) => GlobalKey<FormState>());
  final _nomController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<String> _facilities = [];
  Map<String, dynamic> _locationData = {};
  double _prixEntree = 0.0;
  DateTime _dateDebut = DateTime.now().add(Duration(days: 1));
  DateTime _dateFin = DateTime.now().add(Duration(days: 1, hours: 3));
  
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
  
  List<Categorie> categories = [];
  Categorie? selectedCategory;

  @override
  void initState() {
    super.initState();
    loadCategories();
    
    _animationController = AnimationController(
      duration: Duration(milliseconds: 400),
      vsync: this,
    );

    _nextButtonAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _animationController!, curve: Curves.easeInOut)
    );

    _animationController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationController!.reverse();
      }
    });
    
    _animationController!.repeat(reverse: true);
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
       _showConfirmationDialog();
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
    if (_isUploading) return;
    if (!_validateForm()) return;
    
    setState(() => _isUploading = true);

    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
    
      if (currentUser == null) {
        print("Aucun utilisateur connecté");
        return;
      }
      
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
          
      String adminNom = userDoc.get('nom') + ' ' + userDoc.get('prenom');
      
      final formData = await _prepareFormData();
      
      final eventRef = await _eventService.addEvent(
        currentUser.uid,
        adminNom,
        formData['nom'],
        formData['description'],
        formData['lieuId'],
        formData['lieuNom'],
        formData['latitude'],
        formData['longitude'],
        formData['adresse'],
        formData['ville'],
        formData['categorieId'],
        formData['categorieNom'],
        formData['dateDebut'],
        formData['dateFin'],
        formData['prixEntree'],
        formData['equipements'],
        formData['images'],
        formData['tags'],
        formData['imageCouverture'],
      );
    await PushNotificationMethode().envoyerNotificationCreationEvent(eventRef.id, formData['nom'], FirebaseAuth.instance.currentUser!.uid);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Notification envoyé a l\'équipe.Il donnera son approbation bientôt'),
        backgroundColor: Colors.green,
      )
    );

      _handleSuccess(eventRef.id);
    } catch (e) {
      _handleError(e);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  bool _validateForm() {
    if (_formPageKeys[_currentPage].currentState?.validate() != true) {
      return false;
    }

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez ajouter au moins une image'))
      );
      return false;
    }

    if (selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez sélectionner une catégorie'))
      );
      return false;
    }

    if (_locationData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez sélectionner un lieu pour l\'événement'))
      );
      return false;
    }

    if (_dateDebut.isAfter(_dateFin)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('La date de fin doit être après la date de début'))
      );
      return false;
    }

    return true;
  }

  Future<Map<String, dynamic>> _prepareFormData() async {
    if (_selectedImages.isEmpty) {
      throw Exception("Veuillez ajouter au moins une image");
    }

    final imageUrls = await _cloudinaryService.uploadImages(_selectedImages);

    if (imageUrls.isEmpty) {
      throw Exception("Aucune image n'a pu être uploadée");
    }

    final coverImageIndex = (_coverImageIndex ?? 0).clamp(0, imageUrls.length - 1);

    if (_nomController.text.isEmpty || _descriptionController.text.isEmpty) {
      throw Exception("Le nom et la description sont obligatoires");
    }

    return {
      'nom': _nomController.text,
      'description': _descriptionController.text,
      'categorieId': selectedCategory?.idCategorie ?? '',
      'categorieNom': selectedCategory?.nom ?? '',
      'lieuId': _locationData['lieuId'] ?? '',
      'lieuNom': _locationData['lieuNom'] ?? '',
      'latitude': _locationData['latitude'] ?? 0.0,
      'longitude': _locationData['longitude'] ?? 0.0,
      'adresse': _locationData['adresse'] ?? '',
      'ville': _locationData['ville'] ?? '',
      'dateDebut': _dateDebut,
      'dateFin': _dateFin,
      'prixEntree': _prixEntree,
      'equipements': _facilities,
      'images': imageUrls,
      'imageCouverture': imageUrls[coverImageIndex],
      'tags':_tags
    };
  }

  void _handleSuccess(String eventId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Événement créé avec succès!'),
        backgroundColor: Colors.green,
      )
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => DashboardPage()),
      (route) => false,
    );
  }

  void _handleError(dynamic error) {
    debugPrint('Erreur lors de la soumission: $error');
    
    String errorMessage = 'Une erreur est survenue';
    if (error is FirebaseException) {
      errorMessage = 'Erreur Firebase: ${error.message}';
    } else if (error is Exception) {
      errorMessage = error.toString();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(errorMessage),
        backgroundColor: Colors.red,
      )
    );
  }

void _showConfirmationDialog() {
  final commissionRate = 5.0; 
  final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
  final isDarkMode = themeProvider.isDarkMode;
  final colorScheme = Theme.of(context).colorScheme;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text("Conditions d'utilisation", 
            style: TextStyle(color: colorScheme.onSurface)),
        backgroundColor: colorScheme.surface,
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "En confirmant l'ajout de votre service, vous acceptez :",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface
                ),
              ),
              SizedBox(height: 12),
              _buildConditionItem("✓ Nos conditions générales d'utilisation"),
              _buildConditionItem(
                  "✓ Que votre service sera soumis à validation par notre équipe"),
              _buildConditionItem(
                  "✓ Un délai de traitement de 48h pour la publication"),
              SizedBox(height: 12),
              RichText(
                text: TextSpan(
                  style: TextStyle(color: colorScheme.onSurface),
                  children: [
                    TextSpan(
                      text: "Commission de service : ",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text:
                          "Pour chaque réservation effectuée via notre plateforme, une commission de $commissionRate% sera prélevée sur le montant total. "
                          "Cette commission couvre les frais de service, de promotion et de gestion des paiements.",
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              Text(
                "Souhaitez-vous confirmer l'ajout de votre service avec ces conditions ?",
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: colorScheme.onSurface
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: Text("Annuler", 
                style: TextStyle(color: colorScheme.onSurface.withOpacity(0.7))),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
            ),
            child: Text("Confirmer"),
            onPressed: () {
              Navigator.of(context).pop();
              _submitForm(); 
            },
          ),
        ],
      );
    },
  );
}

Widget _buildConditionItem(String text) {
  final colorScheme = Theme.of(context).colorScheme;
  
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.check_circle, color: Colors.green, size: 20),
        SizedBox(width: 8),
        Expanded(
          child: Text(text, 
              style: TextStyle(color: colorScheme.onSurface)),
        ),
      ],
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: isDarkMode ? colorScheme.background : Colors.grey[100],
      appBar: AppBar(
        backgroundColor: isDarkMode ? colorScheme.surface : Colors.white,
        elevation: 0,
        title: Text(
          'Ajouter un événement',
          style: TextStyle(
            color: isDarkMode ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, 
              color: isDarkMode ? Colors.white : Colors.black87),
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
                    color: colorScheme.primary,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Création de l\'événement en cours...',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface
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
                            _buildStepLabel('Informations', 0),
                            _buildStepLabel('Date & Lieu', 1),
                            _buildStepLabel('Détails', 2),
                            _buildStepLabel('Photos', 3),
                          ],
                        ),
                        SizedBox(height: 8),
                        SizedBox(
                          height: 6,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: (_currentPage + 1) / _totalPages,
                              backgroundColor: isDarkMode 
                                  ? colorScheme.surfaceContainerHighest 
                                  : Colors.grey[300],
                              valueColor: AlwaysStoppedAnimation<Color>(
                                colorScheme.primary,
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
                      _buildInfosBaseForm(),
                      _buildDateLocationForm(),
                      _buildDetailsForm(),
                      _buildPhotosForm(),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDarkMode ? colorScheme.surface : Colors.white,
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
                              icon: Icon(Icons.arrow_back,
                                  color: colorScheme.onSurface),
                              label: Text('Retour',
                                  style: TextStyle(color: colorScheme.onSurface)),
                              onPressed: _previousPage,
                              style: TextButton.styleFrom(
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
                            foregroundColor: colorScheme.onPrimary,
                            backgroundColor: colorScheme.primary,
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

  Widget _buildStepLabel(String label, int step) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final colorScheme = Theme.of(context).colorScheme;
    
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
                ? colorScheme.primary
                : isActive
                    ? colorScheme.primary.withOpacity(0.7)
                    : isDarkMode 
                        ? colorScheme.surfaceContainerHighest 
                        : Colors.grey[300],
            shape: BoxShape.circle,
          ),
          child: Center(
            child: isCurrent
                ? Icon(Icons.edit, 
                    color: Colors.white, size: 16)
                : isActive
                    ? Icon(Icons.check, 
                        color: Colors.white, size: 16)
                    : Text(
                        (step + 1).toString(),
                        style: TextStyle(
                          color: isDarkMode ? Colors.white70 : Colors.grey[600],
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
                ? colorScheme.primary
                : isActive
                    ? colorScheme.onSurface
                    : colorScheme.onSurface.withOpacity(0.6),
            fontSize: 12,
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildInfosBaseForm() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
                color: colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Parlez-nous de cet événement',
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
            SizedBox(height: 24),
            TextFormField(
              controller: _nomController,
              style: TextStyle(color: colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Nom de l\'événement',
                labelStyle: TextStyle(color: colorScheme.onSurface),
                hintText: 'ex: Festival de musique',
                hintStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.5)),
                prefixIcon: Icon(Icons.event, color: colorScheme.onSurface.withOpacity(0.7)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDarkMode 
                        ? colorScheme.outline 
                        : Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: colorScheme.primary, 
                    width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                fillColor: isDarkMode 
                    ? colorScheme.surfaceContainerHighest 
                    : Colors.white,
                filled: true,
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
              style: TextStyle(color: colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Description',
                labelStyle: TextStyle(color: colorScheme.onSurface),
                hintText: 'Décrivez cet événement',
                hintStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.5)),
                prefixIcon: Icon(Icons.description, 
                    color: colorScheme.onSurface.withOpacity(0.7)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDarkMode 
                        ? colorScheme.outline 
                        : Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: colorScheme.primary, 
                    width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                fillColor: isDarkMode 
                    ? colorScheme.surfaceContainerHighest 
                    : Colors.white,
                filled: true,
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
              dropdownColor: isDarkMode 
                  ? colorScheme.surfaceContainerHigh 
                  : Colors.white,
              style: TextStyle(color: colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Catégorie',
                labelStyle: TextStyle(color: colorScheme.onSurface),
                hintText: 'Sélectionnez une catégorie',
                hintStyle: TextStyle(color: colorScheme.onSurface.withOpacity(0.5)),
                prefixIcon: Icon(Icons.category, 
                    color: colorScheme.onSurface.withOpacity(0.7)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDarkMode 
                        ? colorScheme.outline 
                        : Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: colorScheme.primary, 
                    width: 2),
                ),
                fillColor: isDarkMode 
                    ? colorScheme.surfaceContainerHighest 
                    : Colors.white,
                filled: true,
              ),
              value: selectedCategory,
              validator: (value) => value == null ? 'Ce champ est obligatoire' : null,
              items: [
                DropdownMenuItem<Categorie>(
                  value: null,
                  child: Text('Sélectionnez une catégorie', 
                      style: TextStyle(
                        color: colorScheme.onSurface.withOpacity(0.5))),
                ),
                ...categories.map((categorie) {
                  return DropdownMenuItem<Categorie>(
                    value: categorie,
                    child: Text(categorie.nom,
                        style: TextStyle(color: colorScheme.onSurface)),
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
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
                color: colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Quand et où se déroulera l\'événement ?',
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.6),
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
  
  Widget _buildDetailsForm() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
                color: colorScheme.onSurface
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Informations complémentaires sur l\'événement',
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.6), 
                fontSize: 14
              ),
            ),
            SizedBox(height: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Prix d\'entrée',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: colorScheme.onSurface
                  ),
                ),
                SizedBox(height: 12),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: colorScheme.primary,
                    inactiveTrackColor: isDarkMode 
                        ? colorScheme.surfaceContainerHighest 
                        : Colors.grey[300],
                    thumbColor: colorScheme.primary,
                    overlayColor: colorScheme.primary.withOpacity(0.2),
                    valueIndicatorColor: colorScheme.primary,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 10),
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
                    valueIndicatorShape: PaddleSliderValueIndicatorShape(),
                    valueIndicatorTextStyle: TextStyle(
                      color: colorScheme.onPrimary,
                      fontSize: 12,
                    ),
                  ),
                  child: Slider(
                    min: 0,
                    max: 50000,
                    divisions: 100,
                    value: _prixEntree,
                    label: '${_prixEntree.toStringAsFixed(0)} FCFA',
                    onChanged: (value) {
                      setState(() {
                        _prixEntree = value;
                      });
                    },
                  ),
                ),
                Text(
                  'Prix: ${_prixEntree.toStringAsFixed(0)} FCFA',
                  style: TextStyle(
                    fontSize: 14,
                    color: colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                if (_prixEntree == 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      'Mettre 0 pour indiquer que l\'entrée est gratuite',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 20),
            Text(
              'Services disponibles', 
              style: TextStyle(
                fontWeight: FontWeight.bold, 
                fontSize: 16,
                color: colorScheme.onSurface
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
                            ? colorScheme.primary 
                            : colorScheme.onSurface)),
                  selected: isSelected,
                  onSelected: (selected) => setState(() {
                    selected ? _facilities.add(facility) : _facilities.remove(facility);
                  }),
                  selectedColor: colorScheme.primary.withOpacity(0.2),
                  checkmarkColor: colorScheme.primary,
                  backgroundColor: isDarkMode 
                      ? colorScheme.surfaceContainerHighest 
                      : Colors.white,
                  avatar: isSelected 
                      ? Icon(Icons.check, size: 16, color: colorScheme.primary) 
                      : null,
                );
              }).toList(),
            ),
            SizedBox(height: 20),
            Text(
              'Tags du lieu', 
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface
              )),
            SizedBox(height: 12),
            TagSelectionWidget(
              initialSelectedTags: _tags,
              onTagsChanged: (selectedTags) {
                setState(() {
                  _tags = selectedTags;
                });
              },
            ),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
  
  Widget _buildPhotosForm() {
    return AnimatedCard(
      child: Form(
        key: _formPageKeys[3],
        child: PhotoUpload(
          key: _photoUploadKey,
          onImagesChanged: (images, coverIndex) {
            setState(() {
              _selectedImages = images;
              _coverImageIndex = coverIndex;
            });
          },
        )
      ),
    );
  }
}

class AnimatedCard extends StatelessWidget {
  final Widget child;

  const AnimatedCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
        color: isDarkMode 
            ? colorScheme.surfaceContainerHigh 
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}
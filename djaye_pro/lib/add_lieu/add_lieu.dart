import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/add_lieu/location_management_screen.dart';
import 'package:djaye_pro/components/photo_upload.dart';
import 'package:djaye_pro/components/pick_availableHours.dart';
import 'package:djaye_pro/components/pick_maps.dart';
import 'package:djaye_pro/components/tag_selection.dart';
import 'package:djaye_pro/notifications/push_notification_methode.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'dart:io';

class Addlieu extends StatefulWidget {
  const Addlieu({super.key});
  
  @override
  State<Addlieu> createState() {
    return AddlieuState();
  }
}

class AddlieuState extends State<Addlieu> with SingleTickerProviderStateMixin {
  final GlobalKey<PhotoUploadState> _photoUploadKey = GlobalKey();
  final PageController _pageController = PageController();
  final CloudinaryService _cloudinaryService = CloudinaryService();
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
  final hoursController = TextEditingController();
  final _adresseController = TextEditingController();
  final _villeController = TextEditingController();
  final List<String> _facilities = [];
  Map<String, dynamic> locationData = {};
  late HoursManager? _currentHoursManager;
  double _prixMinimum = 0.0;
  double _prixMaximum = 150000.0;
  
  bool _shouldShowPriceRange() {
    if (selectedCategory == null) return false;
    
    final categoriesWithRange = [
      'Bar & Lounge', 
      'Boutique', 
      'Restaurant', 
      'Café', 
      'Hôtel'
    ];
    
    return categoriesWithRange.any((category) => 
      selectedCategory!.nom.toLowerCase() == category.toLowerCase());
  }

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
  double _prixEntree = 0.0;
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
        
        if (selectedCategory != null && !categories.any((c) => c.idCategorie == selectedCategory!.idCategorie)) {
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
    loadCategories();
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
      if (_currentPage == 3 || _formPageKeys[_currentPage].currentState!.validate()) {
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
      
      final lieuRef = await PlaceService().addlieu(
        currentUser.uid,
        adminNom,
        formData['nom'],
        formData['description'],
        formData['categorieId'],
        formData['categorieNom'],
        formData['adresse'],
        formData['ville'],
        formData['latitude'],
        formData['longitude'],
        formData['prixEntree'],
        formData['prixMinimum'],
        formData['prixMaximum'],
        formData['equipements'],
        formData['images'],
        formData['tags'],
        formData['imageCouverture'],
        formData['horaires'],
      );
      
      await PushNotificationMethode().envoyerNotificationCreationLieu(lieuRef.id, formData['nom'], FirebaseAuth.instance.currentUser!.uid);

      _handleSuccess(lieuRef.id);
    } catch (e) {
      _handleError(e);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  bool _validateForm() {
    if (_currentPage < 3 && 
        (_formPageKeys[_currentPage].currentState?.validate() != true)) {
      return false;
    }

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez ajouter au moins une image')));
      return false;
    }

    if (selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez sélectionner une catégorie')));
      return false;
    }

    if (locationData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez sélectionner une localisation')));
      return false;
    }

    final formattedHours = _currentHoursManager?.getFormattedSchedule(context);
    if (formattedHours == 'Aucun horaire défini') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez définir au moins un horaire d\'ouverture')));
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

    if (_nomController.text.isEmpty || 
        _descriptionController.text.isEmpty ||
        _adresseController.text.isEmpty ||
        _villeController.text.isEmpty) {
      throw Exception("Tous les champs textuels doivent être remplis");
    }

    return {
      'nom': _nomController.text,
      'description': _descriptionController.text,
      'categorieId': selectedCategory?.idCategorie ?? '',
      'categorieNom': selectedCategory?.nom ?? '',
      'adresse': _adresseController.text,
      'ville': _villeController.text,
      'latitude': locationData['latitude'] ?? 0.0,
      'longitude': locationData['longitude'] ?? 0.0,
      'prixEntree': _shouldShowPriceRange() ? 0.0 : _prixEntree,
      'prixMinimum': _shouldShowPriceRange() ? _prixMinimum : 0.0,
      'prixMaximum': _shouldShowPriceRange() ? _prixMaximum : 0.0,
      'equipements': _facilities,
      'images': imageUrls,
      'imageCouverture': imageUrls[coverImageIndex],
      'horaires': _currentHoursManager?.getFormattedSchedule(context) ?? '',
      'tags': _tags
    };
  }
  
  void _handleSuccess(String lieuId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Lieu créé avec succès!'),
        backgroundColor: Colors.green,
      )
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => LocationManagementScreen()),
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

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          title: Text(
            "Conditions d'utilisation",
            style: TextStyle(color: theme.colorScheme.onSurface),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "En confirmant l'ajout de votre service, vous acceptez :",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 12),
                _buildConditionItem("✓ Nos conditions générales d'utilisation", theme),
                _buildConditionItem(
                    "✓ Que votre service sera soumis à validation par notre équipe", theme),
                _buildConditionItem(
                    "✓ Un délai de traitement de 48h pour la publication", theme),
                SizedBox(height: 12),
                RichText(
                  text: TextSpan(
                    style: TextStyle(color: theme.colorScheme.onSurface),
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
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: Text(
                "Annuler", 
                style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7))
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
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

  Widget _buildConditionItem(String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        title: Text(
          'Ajouter un lieu',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: theme.colorScheme.onSurface),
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
                    'Création du lieu en cours...',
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
                            _buildStepLabel('Localisation', 1, theme),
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
                              backgroundColor: theme.colorScheme.surface.withOpacity(0.3),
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
                      _buildLocalisationForm(theme),
                      _buildDetailsForm(theme),
                      _buildPhotosForm(theme),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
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
                            foregroundColor: theme.colorScheme.onPrimary,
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
                    : theme.colorScheme.surface.withOpacity(0.3),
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
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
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
              'Parlez-nous de ce lieu de loisir au Bénin',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
            SizedBox(height: 24),
            TextFormField(
              controller: _nomController,
              decoration: InputDecoration(
                labelText: 'Nom du lieu',
                hintText: 'ex: Plage de Fidjrossè',
                prefixIcon: Icon(Icons.place),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Décrivez ce lieu',
                prefixIcon: Icon(Icons.place),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
              decoration: InputDecoration(
                labelText: 'Catégorie',
                hintText: 'Sélectionnez une catégorie',
                prefixIcon: Icon(Icons.category),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              value: selectedCategory,
              validator: (value) => value == null ? 'Ce champ est obligatoire' : null,
              items: [
                DropdownMenuItem<Categorie>(
                  value: null,
                  child: Text(
                    'Sélectionnez une catégorie', 
                    style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5))
                ),),
                ...categories.map((categorie) {
                  return DropdownMenuItem<Categorie>(
                    value: categorie,
                    child: Text(categorie.nom),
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
            TextFormField(
              controller: _adresseController,
              decoration: InputDecoration(
                labelText: 'Adresse',
                prefixIcon: Icon(Icons.location_on),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
              readOnly: true,
            ),
            SizedBox(height: 20),
            TextFormField(
              controller: _villeController,
              decoration: InputDecoration(
                labelText: 'Ville',
                prefixIcon: Icon(Icons.location_city),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
              readOnly: true,
            ),
            SizedBox(height: 20),
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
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
                      icon: Icon(
                        Icons.map, 
                        size: 48, 
                        color: theme.colorScheme.primary
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Carte interactive',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.6)
                      ),
                    ),
                    SizedBox(height: 16),
                    OutlinedButton.icon(
                      icon: Icon(Icons.my_location),
                      label: Text('Utiliser ma position'),
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.primary,
                        side: BorderSide(color: theme.colorScheme.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),
          ],
        ),
      )
    );
  }

  Widget _buildDetailsForm(ThemeData theme) {
    final bool showPriceRange = _shouldShowPriceRange();
    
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
                fontSize: 14
              ),
            ),
            SizedBox(height: 24),
            showPriceRange 
                ? _buildPriceRangeSection(theme) 
                : _buildSinglePriceSection(theme),
            Text(
              'Équipements disponibles', 
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              )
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
            Text(
              'Tags du lieu', 
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              )
            ),
            SizedBox(height: 12),
            TagSelectionWidget(
              initialSelectedTags: _tags,
              onTagsChanged: (selectedTags) {
                setState(() {
                  _tags = selectedTags;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRangeSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fourchette de prix pour les services de ce lieu',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: theme.colorScheme.onSurface,
          ),
        ),
        SizedBox(height: 12),
        _buildPriceSlider(
          value: _prixMinimum,
          label: 'Prix minimum: ${_prixMinimum.toStringAsFixed(0)} FCFA',
          onChanged: (value) => setState(() => _prixMinimum = value),
          theme: theme,
        ),
        SizedBox(height: 16),
        _buildPriceSlider(
          value: _prixMaximum,
          label: 'Prix maximum: ${_prixMaximum.toStringAsFixed(0)} FCFA',
          onChanged: (value) => setState(() => _prixMaximum = value),
          theme: theme,
        ),
        SizedBox(height: 8),
        if (_prixMinimum > _prixMaximum)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              'Le prix minimum doit être inférieur au maximum',
              style: TextStyle(
                color: theme.colorScheme.error,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSinglePriceSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prix d\'entrée standard',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: theme.colorScheme.onSurface,
          ),
        ),
        SizedBox(height: 12),
        _buildPriceSlider(
          value: _prixEntree,
          label: 'Montant: ${_prixEntree.toStringAsFixed(0)} FCFA',
          onChanged: (value) => setState(() => _prixEntree = value),
          showCurrency: true,
          theme: theme,
        ),
        if (_prixEntree == 0)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              'Mettre 0 pour indiquer que l\'entrée est gratuite',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }
  
  Widget _buildPriceSlider({
    required double value,
    String? label,
    required ValueChanged<double> onChanged,
    bool showCurrency = false,
    required ThemeData theme,
  }) {
    final displayValue = showCurrency 
        ? '${value.toStringAsFixed(0)} FCFA' 
        : value.toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: theme.colorScheme.primary,
            inactiveTrackColor: theme.colorScheme.surface.withOpacity(0.3),
            thumbShape: RoundSliderThumbShape(enabledThumbRadius: 10),
            overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
            valueIndicatorShape: PaddleSliderValueIndicatorShape(),
            valueIndicatorTextStyle: TextStyle(
              color: theme.colorScheme.onPrimary,
              fontSize: 12,
            ),
          ),
          child: Slider(
            min: 0,
            max: 150000,
            divisions: 100,
            value: value,
            label: displayValue,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildFacilitiesChips(ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: facilitiesOptions.map((facility) {
        final isSelected = _facilities.contains(facility);
        return FilterChip(
          label: Text(
            facility,
            style: TextStyle(
              color: isSelected 
                  ? theme.colorScheme.primary 
                  : theme.colorScheme.onSurface,
            ),
          ),
          selected: isSelected,
          onSelected: (selected) => setState(() {
            selected ? _facilities.add(facility) : _facilities.remove(facility);
          }),
          selectedColor: theme.colorScheme.primary.withOpacity(0.2),
          checkmarkColor: theme.colorScheme.primary,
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: EdgeInsets.all(16),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: child,
      ),
    );
  }
}
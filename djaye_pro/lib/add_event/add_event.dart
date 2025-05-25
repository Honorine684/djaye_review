import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/add_event/event_management_screen.dart';
import 'package:djaye_pro/components/date_time_picker.dart';
import 'package:djaye_pro/components/location_picker.dart';
import 'package:djaye_pro/components/photo_upload.dart';
import 'package:djaye_pro/components/tag_selection.dart';
import 'package:djaye_pro/notifications/push_notification_methode.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';
import 'dart:io';

class AddEvent extends StatefulWidget {
  const AddEvent({super.key});

  @override
  State<AddEvent> createState() => _AddEventState();
}

class _AddEventState extends State<AddEvent> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController(keepPage: true);
  
  final EventService _eventService = EventService();

  bool _isUploading = false;
  int _currentPage = 0;
  final int _totalPages = 4;
  AnimationController? _animationController;
  Animation<double>? _nextButtonAnimation;
  

  
  final _formPageKeys = List.generate(4, (_) => GlobalKey<FormState>());
  final _nomController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _prixEntreeController = TextEditingController();
  final List<String> _facilities = [];
  Map<String, dynamic> _locationData = {};
  StorageService storageService = StorageService();
  final GlobalKey<PhotoUploadState> photoUploadKey = GlobalKey<PhotoUploadState>();
  
  
  List<File> _selectedImages = [];
  List<File> _selectedVideos = [];
  List<String> _imageUrls = [];
  List<String> _videoUrls = [];
  int _coverImageIndex = 0;
  DateTime _dateDebut = DateTime.now().add(Duration(days: 1));
  DateTime _dateFin = DateTime.now().add(Duration(days: 1, hours: 3));
  List<String> _tags = [];
  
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des catégories'))
        );
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController!.dispose();
    _nomController.dispose();
    _descriptionController.dispose();
    _prixEntreeController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      if (_formPageKeys[_currentPage].currentState!.validate()) {
        if (_currentPage == 3) {
          
          _savePhotoUploadState();
        }
        _pageController.nextPage(
          duration: Duration(milliseconds: 500),
          curve: Curves.easeInOutCubic,
        );
      }
    } else {
      _savePhotoUploadState(); 
       _showConfirmationDialog();
    }
  }

  
  void _savePhotoUploadState() {
    final photoState = photoUploadKey.currentState;
    if (photoState != null) {
      setState(() {
        _selectedImages = photoState.selectedImages;
        _imageUrls = photoState.allImageUrls;
        _coverImageIndex = photoState.coverImageIndex ?? 0;
      });
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      if (_currentPage == 3) {
        
        _savePhotoUploadState();
      }
      _pageController.previousPage(
        duration: Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    }
  }


 void _submitForm() async {
    if (_isUploading) return;
    if (!_validateForm()) return;
    
    _syncMediaFromPhotoUpload();
    
    setState(() => _isUploading = true);
    
    try {
      final totalImages = _imageUrls.length + _selectedImages.length;
      if (totalImages == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Veuillez ajouter au moins une image"))
        );
        setState(() => _isUploading = false);
        return;
      }

      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        print("Aucun utilisateur connecté");
        setState(() => _isUploading = false);
        return;
      }
      
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
          
      String adminNom = userDoc.get('nom') + ' ' + userDoc.get('prenom');
      
      final formData = await _prepareFormData();
      
      print("Vidéos dans formData: ${formData['videos']}");
      print("Nombre de vidéos: ${(formData['videos'] as List).length}");
      
      final eventRef = await _eventService.addEvent(
        currentUser.uid,
        adminNom,
        formData['nom'] ?? '',
        formData['description'] ?? '',
        formData['lieuId'] ?? '',
        formData['lieuNom'] ?? '',
        formData['adresse'] ?? '',
        formData['ville'] ?? '',
        formData['categorieId'] ?? '',
        formData['categorieNom'] ?? '',
        formData['dateDebut'],
        formData['dateFin'],
        formData['prixEntree'] ?? 0.0,
        formData['equipements'] ?? [],
        formData['images'] ?? [],
        formData['videos'] ?? [], 
        formData['tags'] ?? [],
        formData['photoCouverture'] ?? '',
        formData['position'] 
      );

      await PushNotificationMethode().envoyerNotificationCreationEvent(
        eventRef.id, 
        formData['nom'], 
        FirebaseAuth.instance.currentUser!.uid
      );
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Notification envoyé a l\'équipe.Un retour vous sera fait dans les plus brèves délais.'),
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
    try {
      final photoUploadState = photoUploadKey.currentState;
      if (photoUploadState != null) {
        _selectedImages = photoUploadState.selectedImages;
        _selectedVideos = photoUploadState.selectedVideos;
        _imageUrls = photoUploadState.allImageUrls;
        _videoUrls = photoUploadState.allVideoUrls;
        _coverImageIndex = photoUploadState.coverImageIndex ?? 0;
      }

      List<String> uploadedImageUrls = [];
      if (_selectedImages.isNotEmpty) {
        print("Téléchargement de ${_selectedImages.length} images");
        uploadedImageUrls = await storageService.uploadImages(_selectedImages);
        uploadedImageUrls = uploadedImageUrls.where((url) => url.isNotEmpty).toList();
        print("URLs images téléchargées: $uploadedImageUrls");
      }

      List<String> uploadedVideoUrls = [];
      if (_selectedVideos.isNotEmpty) {
        print("Téléchargement de ${_selectedVideos.length} vidéos");
        try {
          uploadedVideoUrls = await storageService.uploadVideos(_selectedVideos);
          uploadedVideoUrls = uploadedVideoUrls.where((url) => url.isNotEmpty).toList();
          print("URLs vidéos téléchargées: $uploadedVideoUrls");
        } catch (e) {
          print("Erreur lors de l'upload des vidéos: $e");
        }
      }

      final filteredImageUrls = _imageUrls.where((url) => url.isNotEmpty).toList();
      final allImageUrls = [...filteredImageUrls, ...uploadedImageUrls];
      
      final filteredVideoUrls = _videoUrls.where((url) => url.isNotEmpty).toList();
      final allVideoUrls = [...filteredVideoUrls, ...uploadedVideoUrls];

      print("Toutes les URLs d'images: $allImageUrls");
      print("Toutes les URLs de vidéos: $allVideoUrls");

      if (allImageUrls.isEmpty) {
        throw Exception("Aucune image disponible après upload");
      }

      final safeIndex = _coverImageIndex.clamp(0, allImageUrls.length - 1);
      print("Index de couverture: $safeIndex pour ${allImageUrls.length} images");
      
      final photoCouverture = allImageUrls[safeIndex];
      if (photoCouverture.isEmpty) {
        throw Exception("L'URL de la photo de couverture est invalide");
      }

      print("URL de la photo de couverture: $photoCouverture");

      if (_nomController.text.isEmpty || _descriptionController.text.isEmpty) {
        throw Exception("Le nom et la description sont obligatoires");
      }
      
      final GeoPoint? position;
      if (_locationData['latitude'] != null && _locationData['longitude'] != null) {
        double lat = _locationData['latitude'] as double? ?? 0.0;
        double lng = _locationData['longitude'] as double? ?? 0.0;
        
        if (lat != 0.0 && lng != 0.0) {
          position = GeoPoint(lat, lng);
          print("Position créée: latitude=$lat, longitude=$lng");
        } else {
          print("Coordonnées invalides: lat=$lat, lng=$lng");
          position = null;
        }
      } else {
        print("Données de localisation manquantes: $_locationData");
        position = null;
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
        'prixEntree': double.tryParse(_prixEntreeController.text) ?? 0.0,
        'equipements': _facilities,
        'images': allImageUrls,
        'videos': allVideoUrls, 
        'tags': _tags,
        'photoCouverture': photoCouverture,
        'position': position 
      };
    } catch (e) {
      print("Erreur dans _prepareFormData: $e");
      rethrow;
    }
  }
  void _syncMediaFromPhotoUpload() {
    final photoUploadState = photoUploadKey.currentState;
    if (photoUploadState != null) {
      setState(() {
        _selectedImages = photoUploadState.selectedImages;
        _selectedVideos = photoUploadState.selectedVideos;
        _imageUrls = photoUploadState.allImageUrls;
        _videoUrls = photoUploadState.allVideoUrls;
        _coverImageIndex = photoUploadState.coverImageIndex ?? 0;
      });
    }
  }

  void _handleSuccess(String eventId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Evenement créé avec succès!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2), 
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => EventManagementScreen(),
      ),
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
   final theme = Theme.of(context);
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('settings')
          .doc('commissions')
          .get(),
      builder: (context, snapshot) {
        // Gestion du chargement
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingDialog();
        }

        // Gestion des erreurs
        if (snapshot.hasError || !snapshot.hasData) {
          return _buildErrorDialog(
            onRetry: () {
              Navigator.of(context).pop();
              _showConfirmationDialog();
            }
          );
        }

        // Récupération des données
        final commissionData = snapshot.data?.data() as Map<String, dynamic>?;
        final commissionRate = commissionData?['eventCommission'] ?? 5.0;
        final minCommission = commissionData?['minEventCommission'] ?? 500;

        return _buildEventCommissionDialog(commissionRate, minCommission);
      },
    ),
  );
}

Widget _buildEventCommissionDialog(double rate, double min) {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  return AlertDialog(
    title: Text(
      "Conditions pour les événements",
      style: TextStyle(color: colorScheme.onSurface),
    ),
    backgroundColor: colorScheme.surface,
    content: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "En confirmant l'ajout de votre événement, vous acceptez :",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 12),
          _buildConditionItem("✓ Nos conditions générales d'utilisation", theme),
          _buildConditionItem(
              "✓ Que votre événement sera soumis à validation", theme),
          _buildConditionItem(
              "✓ Un délai de traitement de 24h pour la publication", theme),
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
                  text: "Pour chaque réservation, une commission de $rate% "
                      "(minimum $min FCFA) sera prélevée. "
                      "Cette commission inclut :",
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 8),
            child: Column(
              children: [
                _buildCommissionDetail("• Gestion des paiements", theme),
                _buildCommissionDetail("• Promotion sur la plateforme", theme),
                _buildCommissionDetail("• Support technique", theme),
              ],
            ),
          ),
          SizedBox(height: 16),
          Text(
            "Confirmez-vous l'ajout avec ces conditions ?",
            style: TextStyle(
              fontStyle: FontStyle.italic,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        child: Text(
          "Annuler",
          style: TextStyle(color: colorScheme.onSurface.withOpacity(0.7)),
        ),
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
}

Widget _buildCommissionDetail(String text, ThemeData theme) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.circle,
          size: 8,
          color: theme.colorScheme.primary,
        ),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 14,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _buildLoadingDialog() {
  final theme = Theme.of(context);
  return AlertDialog(
    backgroundColor: theme.colorScheme.surface,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
        ),
        SizedBox(height: 20),
        Text(
          "Chargement des conditions...",
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 16,
          ),
        ),
      ],
    ),
  );
}

Widget _buildErrorDialog({VoidCallback? onRetry}) {
  final theme = Theme.of(context);
  return AlertDialog(
    backgroundColor: theme.colorScheme.surface,
    title: Text(
      "Erreur de connexion",
      style: TextStyle(
        color: theme.colorScheme.error,
        fontWeight: FontWeight.bold,
      ),
    ),
    content: Text(
      "Impossible de récupérer les taux de commission. Veuillez vérifier votre connexion internet.",
      style: TextStyle(color: theme.colorScheme.onSurface),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(
          "Fermer",
          style: TextStyle(color: theme.colorScheme.onSurface),
        ),
      ),
      if (onRetry != null)
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
          ),
          onPressed: () {
            Navigator.of(context).pop();
            onRetry();
          },
          child: Text(
            "Réessayer",
            style: TextStyle(color: theme.colorScheme.onPrimary),
          ),
        ),
    ],
  );
}
Widget _buildConditionItem(String text,ThemeData theme) {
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
    final theme = themeProvider.getTheme();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          'Ajouter un événement',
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
                    'Création de l\'événement en cours...',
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
    final theme = Theme.of(context);
    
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
                color: theme.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Quand et où se déroulera l\'événement ?',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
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
                labelText: 'Prix',
                hintText: 'A renseigner uniquement si pas de ticket',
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
                hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4), fontSize: 12),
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
  
   Widget _buildPhotosForm(ThemeData theme) {
    return AnimatedCard(
      child: Form(
        key: _formPageKeys[3],
        child: PhotoUpload(
          key: photoUploadKey,
          initialImageUrls: _imageUrls,
          initialVideoUrls: _videoUrls,
          initialCoverIndex: _coverImageIndex,
          onMediaChanged: (images, videos, coverIndex) {
            setState(() {
              _selectedImages = images;
              _selectedVideos = videos;
              _coverImageIndex = coverIndex ?? 0;
            });
          },
        ),
      ),
    );
  }}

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
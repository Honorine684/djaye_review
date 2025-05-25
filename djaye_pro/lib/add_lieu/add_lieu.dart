import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/add_lieu/location_management_screen.dart';
import 'package:djaye_pro/components/phone_number_format.dart';
import 'package:djaye_pro/components/photo_upload.dart';
import 'package:djaye_pro/components/pick_availableHours.dart';
import 'package:djaye_pro/components/pick_maps.dart';
import 'package:djaye_pro/components/tag_selection.dart';
import 'package:djaye_pro/notifications/push_notification_methode.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class Addlieu extends StatefulWidget {
  const Addlieu({super.key});

  @override
  State<Addlieu> createState() {
    return AddlieuState();
  }
}

class AddlieuState extends State<Addlieu> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  final _prixEntreeController = TextEditingController();
  bool _isUploading = false;
  int _currentPage = 0;
  final int _totalPages = 4;
  AnimationController? _animationController;
  Animation<double>? _nextButtonAnimation;
  StorageService storageService = StorageService();
  final photoUploadKey = GlobalKey<PhotoUploadState>();

  final _formPageKeys = List.generate(4, (_) => GlobalKey<FormState>());
  final _nomController = TextEditingController();
  final _descriptionController = TextEditingController();
  final hoursController = TextEditingController();
  final _adresseController = TextEditingController();
  final _villeController = TextEditingController();
  final _telephoneController = TextEditingController();
  final List<String> _facilities = [];
  Map<String, dynamic> locationData = {};
  late HoursManager? _currentHoursManager;

  List<String> _tags = [];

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
  List<Categorie> categories = [];
  Categorie? selectedCategory;
  List<File> _selectedImages = [];
  List<File> _selectedVideos = [];
  List<String> _imageUrls = [];
  List<String> _videoUrls = [];
  int _coverImageIndex = 0;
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
      
      final formData = await prepareFormData();
      
      print("Vidéos dans formData: ${formData['videos']}");
      print("Nombre de vidéos: ${(formData['videos'] as List).length}");
    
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
      formData['numeroTelephone'],
      formData['equipements'],
      formData['images'],
      formData['videos'],
      formData['tags'],
      formData['imageCouverture'],
      formData['horaires'],
    );
    
    await PushNotificationMethode().envoyerNotificationCreationLieu(
        lieuRef.id, formData['nom'], FirebaseAuth.instance.currentUser!.uid);
    
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Notification envoyée à l\'équipe. Un retour vous sera fait dans les plus brefs délais.'),
        backgroundColor: Colors.green));
    
    _handleSuccess(lieuRef.id);
  } catch (e) {
    _handleError(e);
  } finally {
    if (mounted) setState(() => _isUploading = false);
  }

 }
  Future<Map<String, dynamic>> prepareFormData() async {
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

  if (_nomController.text.isEmpty ||
      _descriptionController.text.isEmpty ||
      _adresseController.text.isEmpty ||
      _villeController.text.isEmpty) {
    throw Exception("Tous les champs textuels doivent être remplis");
  }

  String phoneNumberToStore = getCleanPhoneNumber(_telephoneController.text);

  return {
    'nom': _nomController.text,
    'description': _descriptionController.text,
    'categorieId': selectedCategory?.idCategorie ?? '',
    'categorieNom': selectedCategory?.nom ?? '',
    'adresse': _adresseController.text,
    'ville': _villeController.text,
    'latitude': locationData['latitude'] ?? 0.0,
    'longitude': locationData['longitude'] ?? 0.0,
    'prixEntree': double.tryParse(_prixEntreeController.text) ?? 0.0,
    'numeroTelephone': phoneNumberToStore,
    'equipements': _facilities,
    'images': allImageUrls,
    'videos': allVideoUrls, 
    'tags': _tags,
    'imageCouverture': photoCouverture,
    'horaires': _currentHoursManager?.getFormattedSchedule(context) ?? '',
  };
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

  bool _validateForm() {
    if (_currentPage < 3 &&
        (_formPageKeys[_currentPage].currentState?.validate() != true)) {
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Veuillez définir au moins un horaire d\'ouverture')));
      return false;
    }

    return true;
  }

  void _handleSuccess(String lieuId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Lieu créé avec succès!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LocationManagementScreen(),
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

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(errorMessage),
      backgroundColor: Colors.red,
    ));
  }

Widget _buildCommissionDialog(double rate, double min) {
  final theme = Theme.of(context);
  return  AlertDialog(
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
                            "Pour chaque réservation effectuée via notre plateforme, vous devriez verser une commission de $min à partir du \n 5ème mois de présence de ce lieu sur notre plateforme. "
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
}  
void _showConfirmationDialog() {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('settings')
          .doc('commissions')
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text("Chargement des conditions..."),
              ],
            ),
          );
        }

        if (snapshot.hasError) {
          return _buildErrorDialog();
        }

        final commissionData = snapshot.data?.data() as Map<String, dynamic>?;
        final commissionRate = commissionData?['placeCommission'] ?? 5.0;
        final minCommission = commissionData?['minPlaceCommission'] ?? 500;

        return _buildCommissionDialog(commissionRate, minCommission);
      },
    ),
  );
}
Widget _buildErrorDialog() {
  final theme = Theme.of(context);
  return AlertDialog(
    backgroundColor: theme.colorScheme.surface,
    title: Text(
      "Erreur",
      style: TextStyle(color: theme.colorScheme.error),
    ),
    content: Text(
      "Impossible de récupérer les conditions tarifaires. Veuillez vérifier votre connexion ou réessayer ultérieurement.",
      style: TextStyle(color: theme.colorScheme.onSurface),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(
          "Fermer",
          style: TextStyle(color: theme.colorScheme.primary),
        ),
      ),
      TextButton(
        onPressed: () {
          Navigator.of(context).pop();
          _showConfirmationDialog(); // Réessaye
        },
        child: Text(
          "Réessayer",
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ],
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
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = themeProvider.getTheme();

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: theme.appBarTheme.elevation,
        title: Text(
          'Ajouter un lieu',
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
                    'Création du lieu en cours...',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            )
          :
      Column(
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
                        backgroundColor: theme.dividerTheme.color,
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
                          foregroundColor:
                              theme.colorScheme.onSurface.withOpacity(0.7),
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
                    : theme.colorScheme.surfaceContainerHighest,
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
              'Parlez-nous de ce lieu de loisir au Bénin',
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
            TextFormField(
              controller: _descriptionController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Décrivez ce lieu',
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
                fillColor: theme.colorScheme.surfaceContainerHighest,
                filled: true,
              ),
              value: selectedCategory,
              dropdownColor: theme.colorScheme.surface,
              style: TextStyle(color: theme.colorScheme.onSurface),
              validator: (value) =>
                  value == null ? 'Ce champ est obligatoire' : null,
              items: [
                DropdownMenuItem<Categorie>(
                  value: null,
                  child: Text('Sélectionnez une catégorie',
                      style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.6))),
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
              initialSelectedTags: _tags,
              onTagsChanged: (selectedTags) {
                setState(() {
                  _tags = selectedTags;
                });
              },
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
                    : theme.colorScheme.onSurface,
              )),
          selected: isSelected,
          onSelected: (selected) => setState(() {
            selected ? _facilities.add(facility) : _facilities.remove(facility);
          }),
          selectedColor: theme.colorScheme.primary.withOpacity(0.2),
          checkmarkColor: theme.colorScheme.primary,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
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
        color:
            Provider.of<ThemeProvider>(context).getTheme().colorScheme.surface,
        child: child,
      ),
    );
  }
}
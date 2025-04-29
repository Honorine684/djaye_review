import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';
import 'package:djaye_plus/providers/theme_provider.dart';
import 'dart:io';

class EditProfil extends StatefulWidget {
  const EditProfil({super.key});

  @override
  State<EditProfil> createState() => _EditProfilState();
}

class _EditProfilState extends State<EditProfil> {
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = themeProvider.getTheme();
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Modifier le profil',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.check, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: UserInfoForm(),
        ),
      ),
    );
  }
}

class UserInfoForm extends StatefulWidget {
  const UserInfoForm({super.key});

  @override
  _UserInfoFormState createState() => _UserInfoFormState();
}

class _UserInfoFormState extends State<UserInfoForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _websiteController;
  late TextEditingController _locationController;

  bool _isLoading = true;
  String? _photoUrl;
  String? _currentPhotoPath; 
  String? phone;
  String? website;
  String? location;
  final ImagePicker _picker = ImagePicker();
  final FirebaseStorage _storage = FirebaseStorage.instance;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _websiteController = TextEditingController();
    _locationController = TextEditingController();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final User? currentUser = Auth().currentUser;
      if (currentUser != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();

        if (userDoc.exists) {
          setState(() {
            _firstNameController.text = userDoc.get('prenom') ?? '';
            _lastNameController.text = userDoc.get('nom') ?? '';
            _emailController.text = currentUser.email ?? '';
            _phoneController.text = userDoc.get('phone') ?? '';
            _websiteController.text = userDoc.get('website') ?? '';
            _locationController.text = userDoc.get('location') ?? '';
            _photoUrl = userDoc.get('photo');
            _currentPhotoPath = _extractStoragePath(_photoUrl);
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print("Erreur lors du chargement des données: $e");
      setState(() => _isLoading = false);
    }
  }

  String? _extractStoragePath(String? url) {
    if (url == null || url.isEmpty) return null;
    try {
      Uri uri = Uri.parse(url);
      String path = uri.path;
      List<String> parts = path.split('/');
      if (parts.length > 2) {
        return parts.sublist(2).join('/');
      }
      return path;
    } catch (e) {
      print("Erreur lors de l'extraction du chemin: $e");
      return null;
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _isLoading = true);

        final User? currentUser = Auth().currentUser;
        if (currentUser == null) return;

        if (_currentPhotoPath != null) {
          try {
            await _storage.ref(_currentPhotoPath!).delete();
          } catch (e) {
            print("Erreur lors de la suppression de l'ancienne image: $e");
          }
        }

        String fileName = 'user_profiles/${currentUser.uid}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
        File file = File(image.path);
        
        TaskSnapshot snapshot = await _storage.ref(fileName).putFile(
          file,
          SettableMetadata(contentType: 'image/jpeg'),
        );
        
        String downloadUrl = await snapshot.ref.getDownloadURL();

        await _updatePhoto(downloadUrl, fileName);

        setState(() {
          _photoUrl = downloadUrl;
          _currentPhotoPath = fileName;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du téléchargement de l\'image: $e')),
      );
    }
  }

  Future<void> _updatePhoto(String url, String storagePath) async {
    final User? currentUser = Auth().currentUser;
    if (currentUser != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .update({
        'photo': url,
        'photo_storage_path': storagePath, 
      });
    }
  }

  Future<void> _updateUserData() async {
    if (_formKey.currentState!.validate()) {
      try {
        setState(() => _isLoading = true);
        final User? currentUser = Auth().currentUser;
        if (currentUser != null) {
          final updates = {
            'prenom': _firstNameController.text,
            'nom': _lastNameController.text,
            'phone': _phoneController.text,
            'website': _websiteController.text,
            'location': _locationController.text,
          };

          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .update(updates);

          if (_emailController.text != currentUser.email) {
            await currentUser.updateEmail(_emailController.text);
            await FirebaseFirestore.instance
                .collection('users')
                .doc(currentUser.uid)
                .update({'email': _emailController.text});
          }

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profil mis à jour avec succès'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la mise à jour: $e')),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = themeProvider.getTheme();
    final isDarkMode = themeProvider.isDarkMode;
    
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: theme.colorScheme.primary,
        ),
      );
    }

    return Form(
      key: _formKey,
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDarkMode 
                      ? theme.colorScheme.primary.withOpacity(0.3) 
                      : Colors.grey.shade200,
                    width: 2,
                  ),
                  boxShadow: [
                    if (!isDarkMode)
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: isDarkMode 
                    ? theme.colorScheme.surfaceContainerHighest 
                    : Colors.grey[200],
                  backgroundImage: (_photoUrl != null &&
                          _photoUrl!.isNotEmpty &&
                          _photoUrl!.startsWith('http'))
                      ? NetworkImage(_photoUrl!)
                      : null,
                  child: (_photoUrl == null ||
                          _photoUrl!.isEmpty ||
                          !_photoUrl!.startsWith('http'))
                      ? Icon(
                          Icons.person, 
                          size: 50, 
                          color: isDarkMode ? Colors.grey[400] : Colors.grey,
                        )
                      : null,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDarkMode ? theme.colorScheme.surface : Colors.white,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withOpacity(0.3),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.camera_alt, size: 20, color: Colors.white),
                  onPressed: _pickImage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          _buildTextField(context, _firstNameController, 'Prénom', Icons.person),
          const SizedBox(height: 16),
          _buildTextField(context, _lastNameController, 'Nom', Icons.person_outline),
          const SizedBox(height: 16),
          _buildTextField(context, _emailController, 'Email', Icons.email,
              keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 16),
          _buildTextField(context, _phoneController, 'Téléphone', Icons.phone,
              keyboardType: TextInputType.phone),
          const SizedBox(height: 16),
          _buildTextField(context, _websiteController, 'Site web', Icons.language,
              keyboardType: TextInputType.url),
          const SizedBox(height: 16),
          _buildTextField(
              context, _locationController, 'Localisation', Icons.location_on),

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _updateUserData,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: isDarkMode ? 3 : 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'SAUVEGARDER', 
                style: TextStyle(
                  fontSize: 16, 
                  fontWeight: FontWeight.bold
                )
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final theme = themeProvider.getTheme();
    final isDarkMode = themeProvider.isDarkMode;
    
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          icon, 
          color: isDarkMode 
            ? theme.colorScheme.primary.withOpacity(0.8) 
            : theme.colorScheme.primary.withOpacity(0.6),
        ),
        labelStyle: TextStyle(
          color: isDarkMode 
            ? theme.colorScheme.onSurface.withOpacity(0.7) 
            : Colors.grey.shade700,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDarkMode 
              ? const Color(0xFF3E3651) 
              : Colors.grey.shade300,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDarkMode 
              ? const Color(0xFF3E3651) 
              : Colors.grey.shade300,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: theme.colorScheme.primary,
            width: 2,
          ),
        ),
        filled: true,
        fillColor: isDarkMode 
          ? theme.colorScheme.surfaceContainerHighest 
          : Colors.grey.shade50,
      ),
      style: TextStyle(
        color: theme.colorScheme.onSurface,
      ),
      keyboardType: keyboardType,
      validator: (value) {
        if (label == 'Email' && value!.isNotEmpty && !value.contains('@')) {
          return 'Email invalide';
        }
        return null;
      },
    );
  }
}
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class EditProfil extends StatefulWidget {
  const EditProfil({super.key});

  @override
  State<EditProfil> createState() => _EditProfilState();
}

class _EditProfilState extends State<EditProfil> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
       backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
         backgroundColor: Theme.of(context).colorScheme.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Modifier le profil'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
      body: const SingleChildScrollView(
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
  String? phone;
  String? website;
  String? location;
  final ImagePicker _picker = ImagePicker();
  final CloudinaryPublic _cloudinary =
      CloudinaryPublic('ds6emyygd', 'djaye_app');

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
            /*_phoneController.text = userDoc.get('phone') ?? '';
            _websiteController.text = userDoc.get('website') ?? '';
            _locationController.text = userDoc.get('location') ?? '';*/
            _photoUrl = userDoc.get('photo');
            //_photoPublicId = userDoc.get('photoPublicId');
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print("Erreur lors du chargement des données: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _isLoading = true);

        final CloudinaryResponse response = await _cloudinary.uploadFile(
          CloudinaryFile.fromFile(image.path,
              resourceType: CloudinaryResourceType.Image,
              folder: 'user_profiles'),
        );

        await _updatePhoto(response.secureUrl, response.publicId);

        setState(() {
          _photoUrl = response.secureUrl;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        
        SnackBar(
            content: Text('Erreur lors du téléchargement de l\'image: $e')),
      );
    }
  }

  Future<void> _updatePhoto(String url, String publicId) async {
    final User? currentUser = Auth().currentUser;
    if (currentUser != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .update({
        'phone': phone,
        'photo': url,
        'website': website,
        'location': location,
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Form(
      key: _formKey,
      child: Column(
        children: [
          // Section Photo de profil
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(

                radius: 50,
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                backgroundImage: (_photoUrl != null &&
                        _photoUrl!.isNotEmpty &&
                        _photoUrl!.startsWith('http'))
                    ? NetworkImage(_photoUrl!)
                    : null,
                child: (_photoUrl == null ||
                        _photoUrl!.isEmpty ||
                        !_photoUrl!.startsWith('http'))
                    ? const Icon(Icons.person, size: 50, color: Colors.grey)
                    : null,
              ),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: IconButton(
                  icon: const Icon(Icons.camera_alt,
                      size: 20, color: Colors.white),
                  onPressed: _pickImage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Champs de formulaire
          _buildTextField(_firstNameController, 'Prénom', Icons.person),
          const SizedBox(height: 16),
          _buildTextField(_lastNameController, 'Nom', Icons.person_outline),
          const SizedBox(height: 16),
          _buildTextField(_emailController, 'Email', Icons.email,
              keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 16),
          _buildTextField(_phoneController, 'Téléphone', Icons.phone,
              keyboardType: TextInputType.phone),
          const SizedBox(height: 16),
          _buildTextField(_websiteController, 'Site web', Icons.language,
              keyboardType: TextInputType.url),
          const SizedBox(height: 16),
          _buildTextField(
              _locationController, 'Localisation', Icons.location_on),

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _updateUserData,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('SAUVEGARDER', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      filled: true,
    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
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
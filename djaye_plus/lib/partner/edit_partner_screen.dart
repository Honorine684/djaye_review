import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';

class PartnerFormScreen extends StatefulWidget {
  final String? partnershipId; 

  const PartnerFormScreen({super.key, this.partnershipId});

  @override
  _PartnerFormScreenState createState() => _PartnerFormScreenState();
}

class _PartnerFormScreenState extends State<PartnerFormScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final _formKeys = List.generate(2, (index) => GlobalKey<FormState>()); 
  
  final _businessNameController = TextEditingController();
  final _businessTypeController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _commissionRateController = TextEditingController(text: '0.0');
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  
  bool _isExistingPartner = false;
  String? _selectedExistingPartnerId;
  bool _createWithDefaultPassword = true;
  String? _selectedPlaceId;
  List<Map<String, dynamic>> _existingPartners = [];
  List<Map<String, dynamic>> _existingPlaces = [];
  bool _isLoadingPartners = true;
  bool _isLoadingPlaces = true;
  bool _isLoadingPartnerData = false;
  
  String? _niveauPartenariat = 'Standard';
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isSending = false;
  
  bool _isEditMode = false;
  String? _partnerId;
  String? _userId;

  List<String> businessTypes = [
    'Restaurant', 'Bar', 'Café', 'Hôtel', 'Boutique', 
    'Artisanat', 'Site touristique', 'Transport', 'Autre'
  ];
  
  List<String> partnershipLevels = ['Standard', 'Premium', 'Gold'];

  @override
  void initState() {
    super.initState();
    
    _isEditMode = widget.partnershipId != null;
    _partnerId = widget.partnershipId;
    
    _startDate = DateTime.now();
    _endDate = DateTime.now().add(const Duration(days: 365));
    _startDateController.text = DateFormat('dd-MM-yyyy').format(_startDate!);
    _endDateController.text = DateFormat('dd-MM-yyyy').format(_endDate!);
    
    _loadExistingPartners();
    _loadExistingPlaces();
    
    if (_isEditMode) {
      _loadPartnerData();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _businessNameController.dispose();
    _businessTypeController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _commissionRateController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }
  
  Future<void> _loadPartnerData() async {
    setState(() => _isLoadingPartnerData = true);
    
    try {
      final partnershipDoc = await FirebaseFirestore.instance
          .collection('partenariats')
          .doc(_partnerId)
          .get();
      
      if (!partnershipDoc.exists) {
        throw Exception('Partenariat non trouvé');
      }
      
      final partnershipData = partnershipDoc.data()!;
      _userId = partnershipData['userId'];
      
      _selectedPlaceId = partnershipData['entityId'];
      _niveauPartenariat = partnershipData['niveauPartenariat'];
      
      if (partnershipData['datePartenariatDebut'] != null) {
        _startDate = partnershipData['datePartenariatDebut'].toDate();
        _startDateController.text = DateFormat('dd-MM-yyyy').format(_startDate!);
      }
      
      if (partnershipData['datePartenariatFin'] != null) {
        _endDate = partnershipData['datePartenariatFin'].toDate();
        _endDateController.text = DateFormat('dd-MM-yyyy').format(_endDate!);
      }
      
      _commissionRateController.text = partnershipData['tauxCommission'].toString();
      
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_userId)
          .get();
      
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        _businessNameController.text = userData['nom'] ?? '';
        _businessTypeController.text = userData['businessType'] ?? businessTypes.first;
        _emailController.text = userData['email'] ?? '';
        _phoneController.text = userData['phone'] ?? '';
      }
      
      setState(() => _isLoadingPartnerData = false);
    } catch (e) {
      debugPrint("Erreur lors du chargement des données du partenaire: $e");
      setState(() => _isLoadingPartnerData = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur: ${e.toString()}")),
      );
    }
  }

  Future<void> _loadExistingPartners() async {
    setState(() => _isLoadingPartners = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'partenaire')
          .get();
      
      setState(() {
        _existingPartners = snapshot.docs
            .map((doc) => {
                  'id': doc.id,
                  'nom': doc.data()['nom'] ?? 'Sans nom',
                  'email': doc.data()['email'] ?? '',
                })
            .toList();
        _isLoadingPartners = false;
      });
    } catch (e) {
      debugPrint("Erreur lors du chargement des partenaires: $e");
      setState(() => _isLoadingPartners = false);
    }
  }

  Future<void> _loadExistingPlaces() async {
    setState(() => _isLoadingPlaces = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('lieux')
          .get();
      
      setState(() {
        _existingPlaces = snapshot.docs
            .map((doc) => {
                  'id': doc.id,
                  'nom': doc.data()['nom'] ?? 'Sans nom',
                  'adresse': doc.data()['adresse'] ?? 'Aucune adresse',
                })
            .toList();
        _isLoadingPlaces = false;
      });
    } catch (e) {
      debugPrint("Erreur lors du chargement des lieux: $e");
      setState(() => _isLoadingPlaces = false);
    }
  }

  void _nextPage() {
    if (_currentPage < 1) { 
      if (_formKeys[_currentPage].currentState?.validate() ?? false) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    } else {
      _submitForm();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submitForm() async {
    if (!(_formKeys[_currentPage].currentState?.validate() ?? false)) return;
    if (_selectedPlaceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un lieu')),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      if (_isEditMode) {
        await _updatePartner();
      } else if (_isExistingPartner) {
        await _assignEntityToExistingPartner();
      } else {
        await _createNewPartner();
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode 
              ? 'Partenaire mis à jour avec succès !'
              : _isExistingPartner 
                ? 'Affectation réussie !' 
                : 'Partenaire créé avec succès !'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      debugPrint("Erreur: ${e.toString()}");
      setState(() => _isSending = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur: ${e.toString()}")),
      );
    }
  }
  
  Future<void> _updatePartner() async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(_userId).update({
        'nom': _businessNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'businessType': _businessTypeController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance.collection('partenariats').doc(_partnerId).update({
        'niveauPartenariat': _niveauPartenariat,
        'datePartenariatDebut': _startDate,
        'datePartenariatFin': _endDate,
        'tauxCommission': double.parse(_commissionRateController.text),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      final entityType = await _determineEntityType(_selectedPlaceId!);
      await FirebaseFirestore.instance
          .collection(entityType == 'lieu' ? 'lieux' : 'evenements')
          .doc(_selectedPlaceId!)
          .update({
        'partenaireId': _userId,
        'etat':'partenaire',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Erreur lors de la mise à jour du partenaire: $e");
      rethrow;
    }
  }

  Future<void> _assignEntityToExistingPartner() async {
    final entityType = await _determineEntityType(_selectedPlaceId!);
    
    await FirebaseFirestore.instance
        .collection(entityType == 'lieu' ? 'lieux' : 'evenements')
        .doc(_selectedPlaceId!)
        .update({
      'partenaireId': _selectedExistingPartnerId,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance.collection('partenariats').add({
      'userId': _selectedExistingPartnerId,
      'entityId': _selectedPlaceId,
      'entityType': entityType,
      'niveauPartenariat': _niveauPartenariat,
      'datePartenariatDebut': _startDate,
      'datePartenariatFin': _endDate,
      'tauxCommission': double.parse(_commissionRateController.text),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _createNewPartner() async {
    final password = _createWithDefaultPassword ? "1234dd" : _generateRandomPassword();
    final entityType = await _determineEntityType(_selectedPlaceId!);

    final userCredential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: password,
        );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(userCredential.user!.uid)
        .set({
      'nom': _businessNameController.text.trim(),
      'email': _emailController.text.trim(),
      'phone': _phoneController.text.trim(),
      'role': 'partenaire',
      'businessType': _businessTypeController.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance
        .collection(entityType == 'lieu' ? 'lieux' : 'evenements')
        .doc(_selectedPlaceId!)
        .update({
      'partenaireId': userCredential.user!.uid,
      'etat':'partenaire',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance.collection('partenariats').add({
      'userId': userCredential.user!.uid,
      'entityId': _selectedPlaceId,
      'entityType': entityType,
      'niveauPartenariat': _niveauPartenariat,
      'datePartenariatDebut': _startDate,
      'datePartenariatFin': _endDate,
      'tauxCommission': double.parse(_commissionRateController.text),
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _sendWelcomeEmail(
      email: _emailController.text.trim(),
      businessName: _businessNameController.text.trim(),
      password: password,
    );
  }

  Future<String> _determineEntityType(String entityId) async {
    final lieuDoc = await FirebaseFirestore.instance.collection('lieux').doc(entityId).get();
    return lieuDoc.exists ? 'lieu' : 'evenement';
  }

  String _generateRandomPassword() {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return String.fromCharCodes(Iterable.generate(
      10, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  Future<void> _sendWelcomeEmail({
    required String email,
    required String businessName,
    required String password,
  }) async {
    try {
      final subject = 'Bienvenue dans notre programme de partenariat';
      final body = '''
Bonjour $businessName,

Votre compte partenaire a été créé avec succès.

Email: $email
Mot de passe: $password

Vous pouvez vous connecter à l'application dès maintenant.

Cordialement,
L'équipe djaye
''';

      final url = 'mailto:$email?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
      
      if (await canLaunch(url)) {
        await launch(url);
      } else {
        debugPrint("Impossible d'ouvrir le client email");
        await FirebaseFirestore.instance.collection('pending_emails').add({
          'to': email,
          'subject': subject,
          'body': body,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint("Erreur lors de l'envoi de l'email: $e");
      await FirebaseFirestore.instance.collection('email_errors').add({
        'email': email,
        'error': e.toString(),
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate! : _endDate!,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          _startDateController.text = DateFormat('dd-MM-yyyy').format(picked);
        } else {
          _endDate = picked;
          _endDateController.text = DateFormat('dd-MM-yyyy').format(picked);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingPartnerData) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isEditMode ? 'Modifier le partenaire' : 'Ajouter un partenaire'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Modifier le partenaire' : 'Ajouter un partenaire'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _isSending ? null : () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: List.generate(2, (index) {
                return Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: _currentPage >= index
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.primary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
          
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (page) => setState(() => _currentPage = page),
              children: [
                _buildPartnerInfoPage(context), 
                _buildPlaceAndDetailsPage(context), 
              ],
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_currentPage > 0)
                  ElevatedButton(
                    onPressed: _isSending ? null : _previousPage,
                    child: const Text('Précédent'),
                  )
                else
                  const SizedBox(width: 100),
                
                ElevatedButton(
                  onPressed: _isSending ? null : _nextPage,
                  child: Text(
                    _currentPage < 1 
                      ? 'Suivant' 
                      : _isSending 
                        ? 'Envoi...' 
                        : _isEditMode 
                          ? 'Mettre à jour' 
                          : 'Confirmer'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartnerInfoPage(BuildContext context) {
    return Form(
      key: _formKeys[0],
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (!_isEditMode) ...[
              const Text(
                'Type de partenaire',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              RadioListTile<bool>(
                title: const Text('Nouveau partenaire'),
                value: false,
                groupValue: _isExistingPartner,
                onChanged: (value) => setState(() => _isExistingPartner = value!),
              ),
              RadioListTile<bool>(
                title: const Text('Partenaire existant'),
                value: true,
                groupValue: _isExistingPartner,
                onChanged: (value) => setState(() => _isExistingPartner = value!),
              ),
              const SizedBox(height: 20),
            ],
            
            if (!_isEditMode && _isExistingPartner) ...[
              const Text(
                'Sélection du partenaire',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_isLoadingPartners)
                const CircularProgressIndicator()
              else if (_existingPartners.isEmpty)
                const Text('Aucun partenaire disponible')
              else
                DropdownButtonFormField<String>(
                  value: _selectedExistingPartnerId,
                  decoration: const InputDecoration(
                    labelText: 'Sélectionnez un partenaire',
                    border: OutlineInputBorder(),
                  ),
                  items: _existingPartners.map((partner) {
                    return DropdownMenuItem<String>(
                      value: partner['id'],
                      child: Text('${partner['nom']} (${partner['email']})'),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => _selectedExistingPartnerId = value),
                  validator: (value) => value == null ? 'Sélection obligatoire' : null,
                ),
            ] else ...[
              const Text(
                'Informations du partenaire',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _businessNameController,
                decoration: const InputDecoration(
                  labelText: 'Nom du représentant',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value?.isEmpty ?? true ? 'Champ obligatoire' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _businessTypeController.text.isNotEmpty ? 
                       _businessTypeController.text : businessTypes.first,
                decoration: const InputDecoration(
                  labelText: 'Type d\'établissement',
                  border: OutlineInputBorder(),
                ),
                items: businessTypes.map((type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (value) => _businessTypeController.text = value ?? '',
                validator: (value) => value?.isEmpty ?? true ? 'Sélection obligatoire' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                enabled: !_isEditMode, 
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value?.isEmpty ?? true) return 'Email obligatoire';
                  if (!value!.contains('@')) return 'Email invalide';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Téléphone',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              if (!_isEditMode) ...[
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Utiliser le mot de passe par défaut (1234dd)'),
                  value: _createWithDefaultPassword,
                  onChanged: (value) => setState(() => _createWithDefaultPassword = value),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceAndDetailsPage(BuildContext context) {
    return Form(
      key: _formKeys[1],
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text(
              'Lieu et détails du partenariat',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            
            const Text(
              'Sélection du lieu associé',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            if (_isLoadingPlaces)
              const CircularProgressIndicator()
            else if (_existingPlaces.isEmpty)
              const Text('Aucun lieu disponible')
            else
              DropdownButtonFormField<String>(
                value: _selectedPlaceId,
               //  readOnly: _isEditMode, 
                decoration: const InputDecoration(
                  labelText: 'Sélectionnez un lieu',
                  border: OutlineInputBorder(),
                ),
                items: _existingPlaces.map((place) {
                  return DropdownMenuItem<String>(
                    value: place['id'],
                    child: Text('${place['nom']}'),
                  );
                }).toList(),
                onChanged: _isEditMode ? null : (value) => setState(() => _selectedPlaceId = value),
               
                validator: (value) => value == null ? 'Sélection obligatoire' : null,
              ),
            const SizedBox(height: 30),
            
            const Text(
              'Détails du partenariat',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            
            const Text('Niveau de partenariat:'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: partnershipLevels.map((level) {
                return ChoiceChip(
                  label: Text(level),
                  selected: _niveauPartenariat == level,
                  onSelected: (selected) {
                    if (selected) setState(() => _niveauPartenariat = level);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            
            TextFormField(
              controller: _commissionRateController,
              decoration: const InputDecoration(
                labelText: 'Taux de commission (%)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value?.isEmpty ?? true) return 'Champ obligatoire';
                final rate = double.tryParse(value!);
                if (rate == null) return 'Nombre invalide';
                if (rate < 0 || rate > 100) return 'Doit être entre 0 et 100';
                return null;
              },
            ),
            const SizedBox(height: 20),
            
            // Dates
            TextFormField(
              controller: _startDateController,
              decoration: const InputDecoration(
                labelText: 'Date de début',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              readOnly: true,
              onTap: () => _selectDate(context, true),
              validator: (value) => value?.isEmpty ?? true ? 'Champ obligatoire' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _endDateController,
              decoration: const InputDecoration(
                labelText: 'Date de fin',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              readOnly: true,
              onTap: () => _selectDate(context, false),
              validator: (value) => value?.isEmpty ?? true ? 'Champ obligatoire' : null,
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'partner_model.dart';
import 'partner_service.dart';
import 'dart:math'; 

class AddPartnerScreen extends StatefulWidget {
  const AddPartnerScreen({super.key});

  @override
  _AddPartnerScreenState createState() => _AddPartnerScreenState();
}

class _AddPartnerScreenState extends State<AddPartnerScreen> 
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 4; // Ajout d'une nouvelle page pour l'email
  AnimationController? _animationController;
  Animation<double>? _nextButtonAnimation;
final formPageKeys = List.generate(4, (index) => GlobalKey<FormState>());

  // Contrôleurs existants
  final _businessNameController = TextEditingController();
  final _businessTypeController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _commissionRateController = TextEditingController(text: '0.0');
  
  // Nouveaux contrôleurs pour l'email
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  
  String? _niveauPartenariat = 'Standard';
  DateTime? _startDate;
  DateTime? _endDate;
  double _commissionRate = 0.0;
  bool _isSending = false;

  List<String> businessTypes = [
    'Restaurant', 'Bar', 'Café', 'Hôtel', 'Boutique', 
    'Artisanat', 'Site touristique', 'Transport', 'Autre'
  ];
  
  List<String> partnershipLevels = ['Standard', 'Premium', 'Gold'];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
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
    
   _animationController!.repeat(reverse: true, period: const Duration(milliseconds: 800));
    
    // Initialisation des dates
    _startDate = DateTime.now();
    _endDate = DateTime.now().add(const Duration(days: 365));
    _startDateController.text = DateFormat('dd-MM-yyyy').format(_startDate!);
    _endDateController.text = DateFormat('dd-MM-yyyy').format(_endDate!);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController?.dispose();
    _businessNameController.dispose();
    _businessTypeController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _commissionRateController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      if (formPageKeys[_currentPage].currentState?.validate() ?? false) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 500),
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
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _submitForm() async {
    if (!(formPageKeys[_currentPage].currentState?.validate() ?? false)) return;

    setState(() => _isSending = true);

    try {
      final partnerService = Provider.of<PartnerService>(context, listen: false);
      final password = _generateRandomPassword();

      // Création du partenaire avec les nouveaux champs
      final newPartner = Partner(
        businessName: _businessNameController.text.trim(),
        businessType: _businessTypeController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        placeId: 'PLACE-${DateTime.now().millisecondsSinceEpoch}',
        niveauPartenariat: _niveauPartenariat!,
        datePartenariatDebut: _startDate!,
        datePartenariatFin: _endDate!,
        tauxCommission: double.parse(_commissionRateController.text),
        status: 'En attente',
        accountActivated: false,
        temporaryPassword: password,
      );

      // 1. Créer le compte d'authentification
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: newPartner.email,
        password: password,
      );

      // 2. Sauvegarder dans Firestore (sans le mot de passe)
      await partnerService.addPartner(newPartner);

      // 3. Envoyer l'email (à implémenter via Cloud Function)
      await _sendWelcomeEmail(newPartner, password);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Partenaire créé et email envoyé avec succès !'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }  catch (e) {
    debugPrint("Erreur lors de la soumission: ${e.toString()}");
    setState(() => _isSending = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Erreur : ${e.toString()}"),
        backgroundColor: Colors.red,
      ),
    );
  }
  }

  String _generateRandomPassword() {
  const length = 12;
  const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*';
  final random = Random.secure();
  return String.fromCharCodes(
    Iterable.generate(
      length,
      (_) => chars.codeUnitAt(random.nextInt(chars.length)),
    ),
  );
}

  Future<void> _sendWelcomeEmail(Partner partner, String password) async {
    // Implémentation basique - À remplacer par un appel à votre Cloud Function
    final emailContent = """
    Bonjour ${partner.businessName},
    
    Votre compte partenaire a été créé avec succès !
    
    Identifiants de connexion :
    Email: ${partner.email}
    Mot de passe temporaire: $password
    
    Connectez-vous à l'application via : [LIEN_APPLICATION]
    
    Cordialement,
    L'équipe Partenaires
    """;

    // En production, utiliser Firebase Cloud Functions ou SendGrid
    debugPrint('Email à envoyer :\n$emailContent');
    await Future.delayed(const Duration(seconds: 1)); // Simulation
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final initialDate = isStartDate ? _startDate! : _endDate!;
    final firstDate = isStartDate 
        ? DateTime.now().subtract(const Duration(days: 365)) 
        : _startDate!;
    final lastDate = isStartDate 
        ? _endDate! 
        : DateTime.now().add(const Duration(days: 3650));
    
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          _startDateController.text = DateFormat('dd-MM-yyyy').format(_startDate!);
        } else {
          _endDate = picked;
          _endDateController.text = DateFormat('dd-MM-yyyy').format(_endDate!);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter un partenaire'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _isSending ? null : () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Indicateur de progression
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: List.generate(_totalPages, (index) {
                return Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: _currentPage >= index
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
          
          // Pages du formulaire
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (page) {
                setState(() => _currentPage = page);
              },
              children: [
                _buildInfoBasicPage(theme),
                _buildContactPage(theme), // Nouvelle page de contact
                _buildDatePage(theme),
                _buildDetailPage(theme),
              ],
            ),
          ),
          
          // Boutons de navigation
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_currentPage > 0)
                  ElevatedButton.icon(
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Précédent'),
                    onPressed: _isSending ? null : _previousPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  )
                else
                  const SizedBox(width: 120),
                
                ScaleTransition(
                  scale: _nextButtonAnimation!,
                  child: ElevatedButton.icon(
                    icon: Icon(
                      _currentPage < _totalPages - 1 
                          ? Icons.arrow_forward 
                          : Icons.send),
                    label: Text(
                      _currentPage < _totalPages - 1 
                          ? 'Suivant' 
                          : _isSending ? 'Envoi en cours...' : 'Envoyer'),
                    onPressed: _isSending ? null : _nextPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isSending 
                          ? Colors.grey 
                          : theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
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

  // Nouvelle page pour les informations de contact
  Widget _buildContactPage(ThemeData theme) {
    return Form(
      key: formPageKeys[1],
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.contact_mail,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Coordonnées du partenaire',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email*',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'L\'email est obligatoire';
                  }
                  if (!value.contains('@') || !value.contains('.')) {
                    return 'Email invalide';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Téléphone',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 24),
              Card(
                color: theme.colorScheme.primary.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, 
                              color: theme.colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Important',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Un email contenant les identifiants de connexion '
                        'sera envoyé à cette adresse.',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBasicPage(ThemeData theme) {
    return Form(
      key: formPageKeys[0],
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.business,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              SizedBox(height: 24),
              Text(
                'Informations de base',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              SizedBox(height: 24),
              TextFormField(
                controller: _businessNameController,
                decoration: InputDecoration(
                  labelText: 'Nom de l\'établissement',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.store),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer le nom de l\'établissement';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: businessTypes.first,
                decoration: InputDecoration(
                  labelText: 'Type d\'établissement',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
                items: businessTypes.map((type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    _businessTypeController.text = value;
                  }
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez sélectionner un type d\'établissement';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              Card(
                color: theme.colorScheme.primary.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, color: theme.colorScheme.primary),
                          SizedBox(width: 8),
                          Text(
                            'Astuce',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Entrez des informations précises pour faciliter la gestion du partenariat',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDatePage(ThemeData theme) {
    return Form(
     key: formPageKeys[2],
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.date_range,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              SizedBox(height: 24),
              Text(
                'Durée du partenariat',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              SizedBox(height: 24),
              TextFormField(
                controller: _startDateController,
                decoration: InputDecoration(
                  labelText: 'Date de début',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.event),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.calendar_today),
                    onPressed: () => _selectDate(context, true),
                  ),
                ),
                readOnly: true,
                onTap: () => _selectDate(context, true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez sélectionner une date de début';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _endDateController,
                decoration: InputDecoration(
                  labelText: 'Date de fin',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.event_available),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.calendar_today),
                    onPressed: () => _selectDate(context, false),
                  ),
                ),
                readOnly: true,
                onTap: () => _selectDate(context, false),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez sélectionner une date de fin';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              Card(
                color: theme.colorScheme.primary.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, color: theme.colorScheme.primary),
                          SizedBox(width: 8),
                          Text(
                            'Information',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        'La durée du partenariat détermine la période de collaboration et les avantages associés.',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailPage(ThemeData theme) {
    return Form(
      key: formPageKeys[3],
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.settings,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              SizedBox(height: 24),
              Text(
                'Détails du partenariat',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              SizedBox(height: 24),
              Text(
                'Niveau de partenariat',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleMedium?.color,
                ),
              ),
              SizedBox(height: 8),
              Wrap(
                spacing: 8.0,
                children: partnershipLevels.map((level) {
                  final isSelected = _niveauPartenariat == level;
                  return ChoiceChip(
                    label: Text(level),
                    selected: isSelected,
                    selectedColor: theme.colorScheme.primary,
                    backgroundColor: theme.cardColor,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _niveauPartenariat = level;
                        });
                      }
                    },
                  );
                }).toList(),
              ),
              SizedBox(height: 24),
              Text(
                'Taux de commission (%)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleMedium?.color,
                ),
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _commissionRateController,
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Taux de commission',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.percent),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer un taux de commission';
                        }
                        try {
                          final rate = double.parse(value);
                          if (rate < 0 || rate > 100) {
                            return 'Le taux doit être entre 0 et 100';
                          }
                        } catch (e) {
                          return 'Veuillez entrer un nombre valide';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        try {
                          setState(() {
                            _commissionRate = double.parse(value);
                          });
                        } catch (e) {
                          // Ignorer les erreurs de format
                        }
                      },
                    ),
                  ),
                  SizedBox(width: 16),
                  Container(
                    height: 60,
                    width: 60,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${_commissionRate.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 24),
              Card(
                color: theme.cardColor,
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Résumé du partenariat',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.titleMedium?.color,
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildSummaryItem(
                        icon: Icons.business,
                        label: 'Établissement',
                        value: _businessNameController.text.isEmpty ? 'Non spécifié' : _businessNameController.text,
                        theme: theme,
                      ),
                      SizedBox(height: 8),
                      _buildSummaryItem(
                        icon: Icons.category,
                        label: 'Type',
                        value: _businessTypeController.text.isEmpty ? businessTypes.first : _businessTypeController.text,
                        theme: theme,
                      ),
                      SizedBox(height: 8),
                      _buildSummaryItem(
                        icon: Icons.date_range,
                        label: 'Période',
                        value: 'Du ${_startDateController.text} au ${_endDateController.text}',
                        theme: theme,
                      ),
                      SizedBox(height: 8),
                      _buildSummaryItem(
                        icon: Icons.star,
                        label: 'Niveau',
                        value: _niveauPartenariat!,
                        theme: theme,
                      ),
                      SizedBox(height: 8),
                      _buildSummaryItem(
                        icon: Icons.monetization_on,
                        label: 'Commission',
                        value: '${_commissionRateController.text}%',
                        theme: theme,
                      ),
                      SizedBox(height: 8),
                      _buildSummaryItem(
                        icon: Icons.how_to_reg,
                        label: 'Statut initial',
                        value: 'En attente',
                        theme: theme,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required String value,
    required ThemeData theme,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
        SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 14,
            color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
        ),
      ],
    );
  }
}
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class EditPromotionPage extends StatefulWidget {
  final String promoId;
  
  const EditPromotionPage({
    Key? key,
    required this.promoId,
  }) : super(key: key);

  @override
  _EditPromotionPageState createState() => _EditPromotionPageState();
}

class _EditPromotionPageState extends State<EditPromotionPage> {
  final _formKey = GlobalKey<FormState>();
  
  final _titreController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _promoCodeController = TextEditingController();
  final _discountValueController = TextEditingController();
  
  DateTime _validJusquAu = DateTime.now().add(const Duration(days: 7));
  String _discountType = 'percentage';
  
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  
  @override
  void initState() {
    super.initState();
    _loadPromotionData();
  }
  
  @override
  void dispose() {
    _titreController.dispose();
    _descriptionController.dispose();
    _promoCodeController.dispose();
    _discountValueController.dispose();
    super.dispose();
  }
  
  Future<void> _loadPromotionData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      final doc = await FirebaseFirestore.instance
          .collection('promotions')
          .doc(widget.promoId)
          .get();
          
      if (!doc.exists) {
        setState(() {
          _errorMessage = 'Cette promotion n\'existe pas ou a été supprimée.';
          _isLoading = false;
        });
        return;
      }
      
      final data = doc.data() as Map<String, dynamic>;
      
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null || data['created_by'] != currentUser.uid) {
        setState(() {
          _errorMessage = 'Vous n\'êtes pas autorisé à modifier cette promotion.';
          _isLoading = false;
        });
        return;
      }
      
      _titreController.text = data['titre'] ?? '';
      _descriptionController.text = data['description'] ?? '';
      _promoCodeController.text = data['promo_code'] ?? '';
      _discountType = data['remiseType'] ?? 'percentage';
      _discountValueController.text = data['valeurRemise']?.toString() ?? '';
      
      if (data['validJusquAu'] != null) {
        _validJusquAu = (data['validJusquAu'] as Timestamp).toDate();
      }
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Une erreur est survenue lors du chargement de la promotion: $e';
        _isLoading = false;
      });
    }
  }
  
  Future<void> _savePromotion() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Utilisateur non connecté');
      }
      
      final updatedData = {
        'titre': _titreController.text.trim(),
        'description': _descriptionController.text.trim(),
        'promo_code': _promoCodeController.text.trim().isEmpty 
            ? null 
            : _promoCodeController.text.trim(),
        'discount_type': _discountType,
        'discount_value': _discountValueController.text.trim(),
        'validJusquAu': Timestamp.fromDate(_validJusquAu),
        'updated_at': Timestamp.now(),
      };
      
      await FirebaseFirestore.instance
          .collection('promotions')
          .doc(widget.promoId)
          .update(updatedData);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Promotion mise à jour avec succès'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(true); 
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors de la mise à jour: $e';
        _isSaving = false;
      });
    }
  }
  
  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _validJusquAu,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    
    if (picked != null && picked != _validJusquAu) {
      setState(() {
        _validJusquAu = picked;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier la promotion'),
        actions: [
          if (!_isLoading && !_isSaving)
            TextButton.icon(
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete, color: Colors.red),
              label: const Text('Supprimer', style: TextStyle(color: Colors.red)),
            ),
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 60, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Retour'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildForm(),
    );
  }
  
  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Titre de la promotion
            TextFormField(
              controller: _titreController,
              decoration: const InputDecoration(
                labelText: 'Titre de la promotion',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.campaign),
              ),
              maxLength: 50,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Le titre est requis';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
              maxLength: 200,
            ),
            const SizedBox(height: 16),
            
            // Type de remise
            const Text(
              'Type de remise',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            
            // Options pour le type de remise
            Wrap(
              spacing: 10,
              children: [
                _buildDiscountTypeChip('percentage', 'Pourcentage', Icons.percent),
                _buildDiscountTypeChip('fixed', 'Montant fixe', Icons.attach_money),
                _buildDiscountTypeChip('buy_x_get_y', 'Achetez X obtenez Y', Icons.card_giftcard),
              ],
            ),
            const SizedBox(height: 16),
            
            // Valeur de la remise
            TextFormField(
              controller: _discountValueController,
              decoration: InputDecoration(
                labelText: _getDiscountValueLabel(),
                hintText: _getDiscountValueHint(),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.discount),
              ),
              keyboardType: _discountType == 'buy_x_get_y' 
                  ? TextInputType.text 
                  : TextInputType.numberWithOptions(decimal: _discountType == 'fixed'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ce champ est requis';
                }
                if (_discountType == 'percentage') {
                  final percentage = int.tryParse(value);
                  if (percentage == null || percentage <= 0 || percentage > 100) {
                    return 'Entrez un pourcentage valide entre 1 et 100';
                  }
                } else if (_discountType == 'fixed') {
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Entrez un montant valide';
                  }
                } else if (_discountType == 'buy_x_get_y') {
                  if (!value.contains(',')) {
                    return 'Format invalide. Utilisez le format "X,Y"';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Code promo (optionnel)
            TextFormField(
              controller: _promoCodeController,
              decoration: const InputDecoration(
                labelText: 'Code promo (optionnel)',
                hintText: 'Ex: SUMMER20',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.confirmation_number),
              ),
              textCapitalization: TextCapitalization.characters,
              maxLength: 15,
            ),
            const SizedBox(height: 16),
            
            // Date de validité
            InkWell(
              onTap: () => _selectDate(context),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Valable jusqu\'au',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  DateFormat('dd/MM/yyyy').format(_validJusquAu),
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Bouton de sauvegarde
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _savePromotion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Enregistrer les modifications'),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildDiscountTypeChip(String type, String label, IconData icon) {
    final isSelected = _discountType == type;
    
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 18,
            color: isSelected ? Colors.white : Colors.grey[700],
          ),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _discountType = type;
            // Réinitialiser la valeur de remise si nécessaire
            if (_discountType == 'buy_x_get_y' && !_discountValueController.text.contains(',')) {
              _discountValueController.text = '';
            }
          });
        }
      },
    );
  }
  
  String _getDiscountValueLabel() {
    switch (_discountType) {
      case 'percentage':
        return 'Pourcentage de réduction';
      case 'fixed':
        return 'Montant de la réduction (€)';
      case 'buy_x_get_y':
        return 'Format "Achetez X, Obtenez Y"';
      default:
        return 'Valeur de la remise';
    }
  }
  
  String _getDiscountValueHint() {
    switch (_discountType) {
      case 'percentage':
        return 'Ex: 20 (pour 20%)';
      case 'fixed':
        return 'Ex: 5.99';
      case 'buy_x_get_y':
        return 'Ex: 2,1 (Achetez 2, obtenez 1 offert)';
      default:
        return '';
    }
  }
  
  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette promotion ?'),
        content: const Text(
          'Cette action est irréversible. La promotion ne sera plus visible pour vos clients.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deletePromotion();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _deletePromotion() async {
    setState(() {
      _isSaving = true;
    });
    
    try {
      await FirebaseFirestore.instance
          .collection('promotions')
          .doc(widget.promoId)
          .delete();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Promotion supprimée avec succès'),
            backgroundColor: Colors.orange,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors de la suppression: $e';
        _isSaving = false;
      });
    }
  }
}
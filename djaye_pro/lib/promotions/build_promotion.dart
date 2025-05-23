import 'package:djaye_pro/notifications/push_notification_methode.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class PromotionManager extends StatefulWidget {
  final String idItem;
  final String typeItem;

  const PromotionManager({
    super.key,
    required this.idItem,
    required this.typeItem,
  });

  @override
  _PromotionManagerState createState() => _PromotionManagerState();
}

class _PromotionManagerState extends State<PromotionManager> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _discountValueController = TextEditingController();
  final TextEditingController _promoCodeController = TextEditingController();

  // Types de promotions disponibles
  static const Map<String, String> discountTypes = {
    'percentage': 'Pourcentage de réduction',
    'fixed': 'Montant fixe de réduction',
    'x,y': 'Offre spéciale (X pour Y)',
  };

  String _selectedDiscountType = 'percentage';
  DateTime _validFrom = DateTime.now();
  DateTime _validUntil = DateTime.now().add(const Duration(days: 7));
  String _targetType = 'lieu';
  String _targetId = '';
  List<String> _availableTargets = [];
  List<Map<String, dynamic>> _targetElements = [];

  @override
  void initState() {
    super.initState();
    _targetType = widget.typeItem;
    _targetId = widget.idItem;
    _loadAvailableTargets();
  }

  Future<void> _loadAvailableTargets() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (widget.typeItem == 'lieu') {
      final menuItems = await FirebaseFirestore.instance
          .collection('lieux')
          .doc(widget.idItem)
          .collection('menus')
          .where('partenaireId', isEqualTo: user.uid)
          .get();

      setState(() {
        _availableTargets = ['lieu', 'menu_item'];
        _targetElements = menuItems.docs.map((doc) {
          return {
            'id': doc.id,
            'name': doc['nom'] ?? 'Article sans nom',
            'type': 'menu_item'
          };
        }).toList();
      });
    } else if (widget.typeItem == 'event') {
      final tickets = await FirebaseFirestore.instance
          .collection('evenements')
          .doc(widget.idItem)
          .collection('tickets')
          .where('partenaireId', isEqualTo: user.uid)
          .get();

      setState(() {
        _availableTargets = ['event', 'ticket'];
        _targetElements = tickets.docs.map((doc) {
          return {
            'id': doc.id,
            'name': doc['type_ticket'] ?? 'Ticket sans nom',
            'type': 'ticket'
          };
        }).toList();
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _discountValueController.dispose();
    _promoCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des promotions'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildExistingPromotions(),
            _buildPromotionForm(),
          ],
        ),
      ),
    );
  }

  Widget _buildPromotionForm() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Créer une nouvelle promotion',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Titre de la promotion
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Titre de la promotion *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value?.isEmpty ?? true ? 'Ce champ est obligatoire' : null,
                ),
                
                const SizedBox(height: 16),
                
                // Description
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                
                const SizedBox(height: 16),
                
                // Type de promotion
                DropdownButtonFormField<String>(
                  value: _selectedDiscountType,
                  decoration: const InputDecoration(
                    labelText: 'Type de promotion *',
                    border: OutlineInputBorder(),
                  ),
                  items: discountTypes.entries.map((entry) {
                    return DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => _selectedDiscountType = value!),
                ),
                
                const SizedBox(height: 16),
                
                // Valeur de la promotion
                TextFormField(
                  controller: _discountValueController,
                  decoration: InputDecoration(
                    labelText: _getDiscountValueLabel(),
                    border: const OutlineInputBorder(),
                    hintText: _getDiscountValueHint(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) => value?.isEmpty ?? true ? 'Ce champ est obligatoire' : null,
                ),
                
                const SizedBox(height: 16),
                
                // Période de validité
                Row(
                  children: [
                    Expanded(
                      child: _buildDatePicker(
                        label: 'Valide du *',
                        initialDate: _validFrom,
                        onDateSelected: (date) => setState(() => _validFrom = date),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildDatePicker(
                        label: 'Valide jusqu\'au *',
                        initialDate: _validUntil,
                        firstDate: _validFrom,
                        onDateSelected: (date) => setState(() => _validUntil = date),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Code promo optionnel
                TextFormField(
                  controller: _promoCodeController,
                  decoration: const InputDecoration(
                    labelText: 'Code promo (optionnel)',
                    border: OutlineInputBorder(),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Cible de la promotion
                DropdownButtonFormField<String>(
                  value: _targetType,
                  decoration: const InputDecoration(
                    labelText: 'Appliquer à *',
                    border: OutlineInputBorder(),
                  ),
                  items: _availableTargets.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_getTargetLabel(type)),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => _targetType = value!),
                ),
                
                const SizedBox(height: 24),
                
                // Bouton de soumission
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: _savePromotion,
                    child: const Text('Enregistrer la promotion'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDatePicker({
    required String label,
    required DateTime initialDate,
    required Function(DateTime) onDateSelected,
    DateTime? firstDate,
  }) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: initialDate,
          firstDate: firstDate ?? DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (date != null) onDateSelected(date);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        child: Text(DateFormat('dd/MM/yyyy').format(initialDate)),
      ),
    );
  }

  String _getDiscountValueLabel() {
    switch (_selectedDiscountType) {
      case 'percentage':
        return 'Pourcentage de réduction *';
      case 'fixed':
        return 'Montant de la réduction *';
      case 'x,y':
        return 'Offre spéciale *';
      default:
        return 'Valeur de la promotion *';
    }
  }

  String _getDiscountValueHint() {
    switch (_selectedDiscountType) {
      case 'percentage':
        return 'Ex: 20 pour 20% de réduction';
      case 'fixed':
        return 'Ex: 5 pour 500 FCFA de réduction';
      case 'x,y':
        return 'Ex: 2,1 pour "Achetez 2, obtenez 1 gratuit"';
      default:
        return '';
    }
  }

  String _getTargetLabel(String type) {
    switch (type) {
      case 'lieu':
        return 'Tout l\'établissement';
      case 'event':
        return 'Tout l\'événement';
      case 'menu_item':
        return 'Articles spécifiques du menu';
      case 'ticket':
        return 'Types de billets spécifiques';
      default:
        return type;
    }
  }

  Widget _buildExistingPromotions() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('promotions')
          .where('cible_id', isEqualTo: widget.idItem)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(
              child: Text('Aucune promotion active actuellement'),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Promotions actives',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...snapshot.data!.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return _buildPromotionCard(doc.id, data);
            }),
          ],
        );
      },
    );
  }

  Widget _buildPromotionCard(String id, Map<String, dynamic> data) {
    final validUntil = data['validJusquAu'] as Timestamp?;
    final discountType = data['remiseType'] ?? 'percentage';
    final discountValue = data['valeurRemise'] ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
            width: 1,
          ),
        ),
        elevation: 2,
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          title: Text(
            data['titre'] ?? 'Sans titre',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data['description'] ?? ''),
              const SizedBox(height: 8),
              Text(_formatDiscount(discountType, discountValue)),
              const SizedBox(height: 8),
              if (validUntil != null)
                Row(
                  children: [
                    Icon(
                      Icons.date_range,
                      size: 16,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Valable jusqu\'au ${DateFormat('dd/MM/yyyy').format(validUntil.toDate())}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _deletePromotion(id),
          ),
        ),
      ),
    );
  }

  String _formatDiscount(String type, String value) {
    switch (type) {
      case 'percentage':
        return 'Réduction de $value%';
      case 'fixed':
        return 'Réduction de $value€';
      case 'x,y':
        return 'Offre spéciale: Achetez ${value.split(',')[0]}, obtenez ${value.split(',')[1]}';
      default:
        return value;
    }
  }

Future<void> _savePromotion() async {
  if (!_formKey.currentState!.validate()) return;

  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final promotionData = {
      'titre': _titleController.text,
      'description': _descriptionController.text,
      'remiseType': _selectedDiscountType,
      'valeurRemise': _discountValueController.text,
      'validDe': Timestamp.fromDate(_validFrom),
      'validJusquAu': Timestamp.fromDate(_validUntil),
      'typeCible': _targetType,
      'cible_id': _targetType == 'lieu' || _targetType == 'event'
          ? widget.idItem
          : _targetId,
      'promo_code': _promoCodeController.text.isEmpty
          ? null
          : _promoCodeController.text,
      'created_at': FieldValue.serverTimestamp(),
      'created_by': user.uid,
      'partenaireId': user.uid,
    };

    final docRef = await FirebaseFirestore.instance
        .collection('promotions')
        .add(promotionData);
    
    final promoId = docRef.id;
    print("Promotion créée avec l'ID: $promoId");

    await _envoyerNotificationsPromotion(promoId);

    _titleController.clear();
    _descriptionController.clear();
    _discountValueController.clear();
    _promoCodeController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Promotion créée avec succès et notifications envoyées'),
        backgroundColor: Colors.green,
      ),
    );
  } catch (e) {
    print("Erreur lors de la création de la promotion: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Erreur: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}

Future<void> _envoyerNotificationsPromotion(String promoId) async {
  try {
    final pushNotificationMethode = PushNotificationMethode();
    
    String? lieuNom;
    String? eventNom;
    
    if (_targetType == 'lieu') {
      final lieuDoc = await FirebaseFirestore.instance
          .collection('lieux')
          .doc(widget.idItem)
          .get();
      
      if (lieuDoc.exists) {
        final lieuData = lieuDoc.data() as Map<String, dynamic>;
        lieuNom = lieuData['nom'] ?? 'Lieu inconnu';
      }
      
      await pushNotificationMethode.envoyerNotificationNouvellePromo(
        promoId: promoId,
        promoTitre: _titleController.text,
        promoDescription: _descriptionController.text,
        lieuId: widget.idItem,
        lieuNom: lieuNom,
      );
      
    } else if (_targetType == 'event') {
      final eventDoc = await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.idItem)
          .get();
      
      if (eventDoc.exists) {
        final eventData = eventDoc.data() as Map<String, dynamic>;
        eventNom = eventData['nom'] ?? eventData['title'] ?? 'Événement inconnu';
      }
      
      await pushNotificationMethode.envoyerNotificationNouvellePromo(
        promoId: promoId,
        promoTitre: _titleController.text,
        promoDescription: _descriptionController.text,
        eventId: widget.idItem,
        eventNom: eventNom,
      );
      
    } else {
      await pushNotificationMethode.envoyerNotificationNouvellePromo(
        promoId: promoId,
        promoTitre: _titleController.text,
        promoDescription: _descriptionController.text,
      );
    }
    
    print("Notifications promotion envoyées avec succès pour $promoId");
    
  } catch (e) {
    print("Erreur lors de l'envoi des notifications promotion: $e");
  }
}

Future<void> _envoyerNotificationsPromotionAvancee(String promoId) async {
  try {
    final pushNotificationMethode = PushNotificationMethode();
    
    switch (_targetType) {
      case 'lieu':
        final lieuDoc = await FirebaseFirestore.instance
            .collection('lieux')
            .doc(widget.idItem)
            .get();
        
        String lieuNom = 'Lieu inconnu';
        if (lieuDoc.exists) {
          final lieuData = lieuDoc.data() as Map<String, dynamic>;
          lieuNom = lieuData['nom'] ?? lieuNom;
        }
        
        await pushNotificationMethode.envoyerNotificationNouvellePromo(
          promoId: promoId,
          promoTitre: _titleController.text,
          promoDescription: _descriptionController.text,
          lieuId: widget.idItem,
          lieuNom: lieuNom,
        );
              break;
        
      case 'event':
        final eventDoc = await FirebaseFirestore.instance
            .collection('events')
            .doc(widget.idItem)
            .get();
        
        String eventNom = 'Événement inconnu';
        if (eventDoc.exists) {
          final eventData = eventDoc.data() as Map<String, dynamic>;
          eventNom = eventData['nom'] ?? eventData['title'] ?? eventNom;
        }
        
        await pushNotificationMethode.envoyerNotificationNouvellePromo(
          promoId: promoId,
          promoTitre: _titleController.text,
          promoDescription: _descriptionController.text,
          eventId: widget.idItem,
          eventNom: eventNom,
        );
              break;
        
      case 'utilisateur':
        await pushNotificationMethode.envoyerNotificationPromoCiblee(
          promoId: promoId,
          promoTitre: _titleController.text,
          promoDescription: _descriptionController.text,
          userIds: [_targetId], 
        );
              break;
        
      default:
        await pushNotificationMethode.envoyerNotificationNouvellePromo(
          promoId: promoId,
          promoTitre: _titleController.text,
          promoDescription: _descriptionController.text,
        );
        break;
    }
    
  } catch (e) {
    print("Erreur lors de l'envoi des notifications promotion avancées: $e");
  }
}


  Future<void> _deletePromotion(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: const Text('Voulez-vous vraiment supprimer cette promotion ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Supprimer',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance.collection('promotions').doc(id).delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Promotion supprimée'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
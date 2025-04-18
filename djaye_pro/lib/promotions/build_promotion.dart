import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class PromotionManager extends StatefulWidget {
  final String idItem;
  final String typeItem;

  const PromotionManager({
    Key? key,
    required this.idItem,
    required this.typeItem,
  }) : super(key: key);

  @override
  _PromotionManagerState createState() => _PromotionManagerState();
}

class _PromotionManagerState extends State<PromotionManager> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _controllerTitre = TextEditingController();
  final TextEditingController _controllerDescription = TextEditingController();
  final TextEditingController _controllerValeurRemise = TextEditingController();
  final TextEditingController _controllerCodePromo = TextEditingController();

  String _typeRemise = 'percentage';
  DateTime _valideDu = DateTime.now();
  DateTime _valideJusquau = DateTime.now().add(const Duration(days: 7));
  String _typeCible = 'lieu';
  String _idCible = '';
  List<String> _ciblesDisponibles = [];
  List<Map<String, dynamic>> _elementsCibles = [];
  @override
  void initState() {
    super.initState();
    _typeCible = widget.typeItem;
    _idCible = widget.idItem;
    _chargerCiblesDisponibles();
  }

  Future<void> _chargerCiblesDisponibles() async {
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
        _ciblesDisponibles = ['lieu', 'menu_item'];
        _elementsCibles = menuItems.docs.map((doc) {
          return {
            'id': doc.id,
            'nom': doc['nom'] ?? 'Article sans nom',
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
        _ciblesDisponibles = ['event', 'ticket'];
        _elementsCibles = tickets.docs.map((doc) {
          return {
            'id': doc.id,
            'nom': doc['type_ticket'] ?? 'Ticket sans nom',
            'type': 'ticket'
          };
        }).toList();
      });
    }
  }

  @override
  void dispose() {
    _controllerTitre.dispose();
    _controllerDescription.dispose();
    _controllerValeurRemise.dispose();
    _controllerCodePromo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gérer les promotions',
            style: TextStyle(fontWeight: FontWeight.w500)),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _construirePromotionsExistantes(),
            Padding(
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
                          'Nouvelle promotion',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _controllerTitre,
                          decoration: const InputDecoration(
                            labelText: 'Titre de la promotion',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez entrer un titre';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _controllerDescription,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _typeCible,
                          decoration: const InputDecoration(
                            labelText: 'Appliquer la promotion à',
                            border: OutlineInputBorder(),
                          ),
                          items: _ciblesDisponibles.map((String type) {
                            String label = '';
                            switch (type) {
                              case 'lieu':
                                label = 'Tout l\'établissement';
                                break;
                              case 'event':
                                label = 'Tout l\'événement';
                                break;
                              case 'menu_item':
                                label = 'Article du menu';
                                break;
                              case 'ticket':
                                label = 'Type de ticket';
                                break;
                            }
                            return DropdownMenuItem(
                              value: type,
                              child: Text(label),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _typeCible = value!;
                            });
                          },
                        ),
                        if (_typeCible == 'menu_item' || _typeCible == 'ticket')
                          Padding(
                            padding: const EdgeInsets.only(top: 16.0),
                            child: DropdownButtonFormField<String>(
                              decoration: InputDecoration(
                                labelText: _typeCible == 'menu_item'
                                    ? 'Sélectionner un article'
                                    : 'Sélectionner un ticket',
                                border: const OutlineInputBorder(),
                              ),
                              items: _elementsCibles
                                  .map<DropdownMenuItem<String>>((element) {
                                return DropdownMenuItem<String>(
                                  value: element['id'] as String,
                                  child: Text(element['nom'] as String),
                                );
                              }).toList(),
                              onChanged: (String? value) {
                                setState(() {
                                  _idCible = value!;
                                });
                              },
                              validator: (value) {
                                if ((_typeCible == 'menu_item' ||
                                        _typeCible == 'ticket') &&
                                    (value == null || value.isEmpty)) {
                                  return 'Sélection obligatoire';
                                }
                                return null;
                              },
                            ),
                          ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _controllerValeurRemise,
                          decoration: InputDecoration(
                            labelText: _typeRemise == 'percentage'
                                ? 'Pourcentage de remise'
                                : _typeRemise == 'fixed'
                                    ? 'Montant de la remise ()'
                                    : 'Format: X,Y (ex: 2,1 pour acheter 2 obtenir 1)',
                            border: const OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Valeur requise';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final DateTime? date = await showDatePicker(
                                    context: context,
                                    initialDate: _valideDu,
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now()
                                        .add(const Duration(days: 365)),
                                  );
                                  if (date != null) {
                                    setState(() {
                                      _valideDu = date;
                                    });
                                  }
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Valide du',
                                    border: OutlineInputBorder(),
                                  ),
                                  child: Text(
                                    DateFormat('dd/MM/yyyy').format(_valideDu),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final DateTime? date = await showDatePicker(
                                    context: context,
                                    initialDate: _valideJusquau,
                                    firstDate: _valideDu,
                                    lastDate: DateTime.now()
                                        .add(const Duration(days: 365)),
                                  );
                                  if (date != null) {
                                    setState(() {
                                      _valideJusquau = date;
                                    });
                                  }
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Valide jusqu\'au',
                                    border: OutlineInputBorder(),
                                  ),
                                  child: Text(
                                    DateFormat('dd/MM/yyyy')
                                        .format(_valideJusquau),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _controllerCodePromo,
                          decoration: const InputDecoration(
                            labelText: 'Code promo (optionnel)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _typeCible,
                          decoration: const InputDecoration(
                            labelText: 'Appliquer la promotion à',
                            border: OutlineInputBorder(),
                          ),
                          items: _ciblesDisponibles.map((String type) {
                            String label = '';
                            switch (type) {
                              case 'lieu':
                                label = 'Tout l\'établissement';
                                break;
                              case 'event':
                                label = 'Tout l\'événement';
                                break;
                              case 'menu_item':
                                label = 'Articles spécifiques du menu';
                                break;
                              case 'ticket':
                                label = 'Types de billets spécifiques';
                                break;
                            }
                            return DropdownMenuItem(
                              value: type,
                              child: Text(label),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _typeCible = value!;
                            });
                          },
                        ),
                        const SizedBox(height: 24),
                        Center(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 32, vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: _sauvegarderPromotion,
                            child: const Text('Enregistrer la promotion'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirePromotionsExistantes() {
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
            child: Text('Aucune promotion disponible actuellement'),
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
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final promo = snapshot.data!.docs[index];
              final data = promo.data() as Map<String, dynamic>;

              final validUntil = data['validJusquAu'] as Timestamp?;
             // final validFrom = data['valid_de'] as Timestamp?;

              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.2),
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
                                  color:
                                      Theme.of(context).colorScheme.secondary,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _supprimerPromotion(promo.id),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );
    },
  );
}

  Future<void> _sauvegarderPromotion() async {
    if (_formKey.currentState!.validate()) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) return;

        final promotionData = {
          'titre': _controllerTitre.text,
          'description': _controllerDescription.text,
          'remiseType': _typeRemise,
          'valeurRemise': _controllerValeurRemise.text,
          'validDe': Timestamp.fromDate(_valideDu),
          'validJusquAu': Timestamp.fromDate(_valideJusquau),
          'typeCible': _typeCible,
          'cible_id': _typeCible == 'lieu' || _typeCible == 'event'
              ? widget.idItem
              : _idCible,
          'promo_code': _controllerCodePromo.text.isEmpty
              ? null
              : _controllerCodePromo.text,
          'created_at': FieldValue.serverTimestamp(),
          'created_by': user.uid,
          'partenaireId': user.uid,
        };

        await FirebaseFirestore.instance
            .collection('promotions')
            .add(promotionData);

        _formKey.currentState!.reset();
        _controllerTitre.clear();
        _controllerDescription.clear();
        _controllerValeurRemise.clear();
        _controllerCodePromo.clear();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Promotion ajoutée avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  Future<void> _supprimerPromotion(String idPromo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content:
            const Text('Êtes-vous sûr de vouloir supprimer cette promotion ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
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
        await FirebaseFirestore.instance
            .collection('promotions')
            .doc(idPromo)
            .delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Promotion supprimée'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la suppression: $e')),
        );
      }
    }
  }
}



import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class ProduitsPage extends StatefulWidget {
  const ProduitsPage({super.key});

  @override
  State<ProduitsPage> createState() => _ProduitsPageState();
}

class _ProduitsPageState extends State<ProduitsPage> {
  final List<Map<String, dynamic>> _produits = [
    {
      'id': 1,
      'nom': 'Riz au gras poulet',
      'prix': 3500,
      'description': 'Riz au gras traditionnel béninois avec poulet braisé et légumes',
      'categorie': 'Plats principaux',
      'image': null,
      'disponible': true,
    },
    {
      'id': 2,
      'nom': 'Poisson braisé garni',
      'prix': 4000,
      'description': 'Poisson tilapia braisé accompagné d\'alloco et de légumes',
      'categorie': 'Plats principaux',
      'image': null,
      'disponible': true,
    },
    {
      'id': 3,
      'nom': 'Pâte rouge aux légumes',
      'prix': 2500,
      'description': 'Pâte traditionnelle avec sauce tomate épicée et légumes frais',
      'categorie': 'Plats principaux',
      'image': null,
      'disponible': false,
    },
    {
      'id': 4,
      'nom': 'Jus de bissap',
      'prix': 800,
      'description': 'Jus naturel d\'hibiscus rafraîchissant',
      'categorie': 'Boissons',
      'image': null,
      'disponible': true,
    },
    {
      'id': 5,
      'nom': 'Dégué',
      'prix': 1000,
      'description': 'Yaourt à base de mil fermenté et lait sucré',
      'categorie': 'Desserts',
      'image': null,
      'disponible': true,
    },
  ];

  final List<String> _categories = [
    'Tous',
    'Plats principaux',
    'Entrées',
    'Desserts',
    'Boissons',
    'Spécialités'
  ];

  String _categorieSelectionnee = 'Tous';
  bool _afficherNonDisponibles = false;

  List<Map<String, dynamic>> get _produitsFiltres {
    return _produits.where((produit) {
      final correspondsCategorie = _categorieSelectionnee == 'Tous' ||
          produit['categorie'] == _categorieSelectionnee;
      final correspondsDispo =
          _afficherNonDisponibles || produit['disponible'] == true;
      return correspondsCategorie && correspondsDispo;
    }).toList();
  }

  void _supprimerProduit(int id) {
    setState(() {
      _produits.removeWhere((produit) => produit['id'] == id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Produit supprimé')),
    );
  }

  Future<void> _selectionnerImage(int id) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        final index = _produits.indexWhere((produit) => produit['id'] == id);
        if (index != -1) {
          _produits[index]['image'] = File(pickedFile.path);
        }
      });
    }
  }

  void _ajouterProduit() {
    // Générer un nouvel ID (simple pour cet exemple)
    final newId = _produits.isEmpty ? 1 : _produits.map((p) => p['id']).reduce((a, b) => a > b ? a : b) + 1;

    showDialog(
      context: context,
      builder: (context) => _ProduitsFormDialog(
        onSave: (nom, prix, description, categorie, disponible, image) {
          setState(() {
            _produits.add({
              'id': newId,
              'nom': nom,
              'prix': prix,
              'description': description,
              'categorie': categorie,
              'disponible': disponible,
              'image': image,
            });
          });
        },
        categories: _categories.where((c) => c != 'Tous').toList(),
      ),
    );
  }

  void _modifierProduit(int id) {
    final produit = _produits.firstWhere((p) => p['id'] == id);
    
    showDialog(
      context: context,
      builder: (context) => _ProduitsFormDialog(
        nom: produit['nom'],
        prix: produit['prix'],
        description: produit['description'],
        categorie: produit['categorie'],
        disponible: produit['disponible'],
        image: produit['image'],
        onSave: (nom, prix, description, categorie, disponible, image) {
          setState(() {
            final index = _produits.indexWhere((p) => p['id'] == id);
            _produits[index] = {
              'id': id,
              'nom': nom,
              'prix': prix,
              'description': description,
              'categorie': categorie,
              'disponible': disponible,
              'image': image,
            };
          });
        },
        categories: _categories.where((c) => c != 'Tous').toList(),
      ),
    );
  }

  void _toggleDisponibilite(int id) {
    setState(() {
      final index = _produits.indexWhere((produit) => produit['id'] == id);
      if (index != -1) {
        _produits[index]['disponible'] = !_produits[index]['disponible'];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(
        locale: 'fr_XOF', symbol: 'FCFA', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des produits'),
        actions: [
          IconButton(
            icon: Icon(_afficherNonDisponibles
                ? Icons.visibility_off
                : Icons.visibility),
            onPressed: () {
              setState(() {
                _afficherNonDisponibles = !_afficherNonDisponibles;
              });
            },
            tooltip: _afficherNonDisponibles
                ? 'Masquer les produits non disponibles'
                : 'Afficher tous les produits',
          ),
        ],
      ),
      body: Column(
        children: [
          // Catégories
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(_categories[index]),
                    selected: _categorieSelectionnee == _categories[index],
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _categorieSelectionnee = _categories[index];
                        });
                      }
                    },
                  ),
                );
              },
            ),
          ),

          // Liste des produits
          Expanded(
            child: _produitsFiltres.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.no_food,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Aucun produit trouvé',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _produitsFiltres.length,
                    itemBuilder: (context, index) {
                      final produit = _produitsFiltres[index];
                      
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Image ou placeholder
                              GestureDetector(
                                onTap: () => _selectionnerImage(produit['id']),
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                    image: produit['image'] != null
                                        ? DecorationImage(
                                            image: FileImage(produit['image']),
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                                  ),
                                  child: produit['image'] == null
                                      ? const Icon(Icons.add_a_photo,
                                          color: Colors.grey)
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 16),
                              
                              // Informations du produit
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            produit['nom'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          formatCurrency.format(produit['prix']),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green[700],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      produit['description'],
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.blue[100],
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            produit['categorie'],
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.blue[800],
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Switch(
                                          value: produit['disponible'],
                                          onChanged: (_) => _toggleDisponibilite(
                                              produit['id']),
                                        ),
                                        const Text('Disponible'),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (_produitsFiltres.isNotEmpty)
              TextButton.icon(
                onPressed: () {
                  if (_produitsFiltres.isNotEmpty) {
                    _modifierProduit(_produitsFiltres[0]['id']);
                  }
                },
                icon: const Icon(Icons.edit),
                label: const Text('Modifier'),
              ),
            if (_produitsFiltres.isNotEmpty)
              TextButton.icon(
                onPressed: () {
                  if (_produitsFiltres.isNotEmpty) {
                    _supprimerProduit(_produitsFiltres[0]['id']);
                  }
                },
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text('Supprimer', style: TextStyle(color: Colors.red)),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ajouterProduit,
        label: const Text('Ajouter un produit'),
        icon: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}

class _ProduitsFormDialog extends StatefulWidget {
  final String? nom;
  final int? prix;
  final String? description;
  final String? categorie;
  final bool? disponible;
  final File? image;
  final List<String> categories;
  final Function(String nom, int prix, String description, String categorie,
      bool disponible, File? image) onSave;

  const _ProduitsFormDialog({
    required this.onSave,
    required this.categories,
    this.nom,
    this.prix,
    this.description,
    this.categorie,
    this.disponible,
    this.image,
  });

  @override
  State<_ProduitsFormDialog> createState() => _ProduitsFormDialogState();
}

class _ProduitsFormDialogState extends State<_ProduitsFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nomController;
  late TextEditingController _prixController;
  late TextEditingController _descriptionController;
  late String _categorie;
  late bool _disponible;
  File? _image;

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController(text: widget.nom ?? '');
    _prixController =
        TextEditingController(text: widget.prix?.toString() ?? '');
    _descriptionController =
        TextEditingController(text: widget.description ?? '');
    _categorie = widget.categorie ?? widget.categories.first;
    _disponible = widget.disponible ?? true;
    _image = widget.image;
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prixController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.nom == null ? 'Ajouter un produit' : 'Modifier le produit'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Image
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                    image: _image != null
                        ? DecorationImage(
                            image: FileImage(_image!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _image == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.add_a_photo, size: 32),
                            SizedBox(height: 8),
                            Text('Ajouter une image'),
                          ],
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),

              // Nom
              TextFormField(
                controller: _nomController,
                decoration: const InputDecoration(
                  labelText: 'Nom du produit',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer un nom';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Prix
              TextFormField(
                controller: _prixController,
                decoration: const InputDecoration(
                  labelText: 'Prix (FCFA)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer un prix';
                  }
                  try {
                    int.parse(value);
                  } catch (e) {
                    return 'Prix invalide';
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
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Catégorie
              DropdownButtonFormField<String>(
                value: _categorie,
                decoration: const InputDecoration(
                  labelText: 'Catégorie',
                  border: OutlineInputBorder(),
                ),
                items: widget.categories.map((String categorie) {
                  return DropdownMenuItem<String>(
                    value: categorie,
                    child: Text(categorie),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _categorie = newValue;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Disponibilité
              SwitchListTile(
                title: const Text('Disponible'),
                value: _disponible,
                onChanged: (bool value) {
                  setState(() {
                    _disponible = value;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              widget.onSave(
                _nomController.text,
                int.parse(_prixController.text),
                _descriptionController.text,
                _categorie,
                _disponible,
                _image,
              );
              Navigator.pop(context);
            }
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
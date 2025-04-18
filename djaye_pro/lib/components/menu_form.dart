import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class MenuEditorScreen extends StatefulWidget {
  final String lieuId;
  const MenuEditorScreen(this.lieuId, {super.key});

  @override
  _MenuEditorScreenState createState() => _MenuEditorScreenState();
}

class _MenuEditorScreenState extends State<MenuEditorScreen> {
  List<MenuItem> menuItems = [
    MenuItem(name: '', price: 0, category: 'Entrées', image: null),
    MenuItem(name: '', price: 0, category: 'Plats Principaux', image: null),
  ];

  final TextEditingController _menuNameController = TextEditingController();
  final TextEditingController _menuDescriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Éditeur de Menu', style: TextStyle(fontWeight: FontWeight.w300)),
        centerTitle: true,
        elevation: 0,
        actions: [
          _isSaving
            ? Padding(
                padding: EdgeInsets.all(8.0),
                child: Center(child: CircularProgressIndicator(color: Colors.white)),
              )
            : IconButton(
                icon: Icon(Icons.save),
                onPressed: _saveMenu,
              ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFF5F5F5)],
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              _buildHeader(),
              SizedBox(height: 24),
              ..._buildCategorySections(),
              _buildAddCategoryButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _menuNameController,
              decoration: InputDecoration(
                labelText: 'Nom du Menu',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.menu_book),
              ),
              style: TextStyle(fontSize: 18),
            ),
            SizedBox(height: 12),
            TextField(
              controller: _menuDescriptionController,
              decoration: InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCategorySections() {
    List<Widget> widgets = [];
    Set<String> categories = menuItems.map((item) => item.category).toSet();

    for (String category in categories) {
      widgets.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      category,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.brown[700],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.edit, size: 20),
                  onPressed: () => _editCategory(category),
                ),
              ],
            ),
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  ...menuItems
                      .where((item) => item.category == category)
                      .map((item) => _buildMenuItemRow(item))
                      ,
                  _buildAddCategoryItemButton(category),
                ],
              ),
            ),
            SizedBox(height: 24),
          ],
        ),
      );
    }
    return widgets;
  }

  Widget _buildMenuItemRow(MenuItem item) {
    int index = menuItems.indexOf(item);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                children: [
                  GestureDetector(
                    onTap: () => _pickImageForItem(index),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                        image: menuItems[index].image != null
                            ? DecorationImage(
                                image: FileImage(menuItems[index].image!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: menuItems[index].image == null
                          ? Icon(Icons.add_a_photo, color: Colors.grey[500])
                          : null,
                    ),
                  ),
                  if (menuItems[index].image != null)
                    Positioned(
                      top: -8,
                      right: -8,
                      child: IconButton(
                        icon: Icon(Icons.cancel, color: Colors.red),
                        iconSize: 20,
                        onPressed: () => _removeImage(index),
                      ),
                    ),
                ],
              ),
              SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Nom du plat',
                    border: InputBorder.none,
                  ),
                  style: TextStyle(fontSize: 13),
                  onChanged: (value) => menuItems[index].name = value,
                ),
              ),
              SizedBox(width: 10),
              SizedBox(
                width: 80,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Prix',
                    border: InputBorder.none,
                    prefixText: 'cfa ',
                  ),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(fontSize: 13),
                  onChanged: (value) => menuItems[index].price = double.tryParse(value) ?? 0,
                ),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.grey),
                onPressed: () => _removeItem(index),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddCategoryItemButton(String category) {
    return InkWell(
      onTap: () => _addNewItem(category),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, size: 18, color: Colors.grey),
            SizedBox(width: 8),
            Text(
              'Ajouter un plat',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddCategoryButton() {
    return Padding(
      padding: EdgeInsets.only(top: 16),
      child: ElevatedButton.icon(
        icon: Icon(Icons.category),
        label: Text('Ajouter une Catégorie'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.brown[600],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
        onPressed: _addNewCategory,
      ),
    );
  }

  Future<void> _pickImageForItem(int index) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        menuItems[index].image = File(image.path);
      });
    }
  }

  void _addNewItem(String category) {
    setState(() {
      menuItems.add(MenuItem(
        name: '', 
        price: 0, 
        category: category,
        image: null,
      ));
    });
  }
  
  void _removeImage(int index) {
    setState(() {
      menuItems[index].image = null;
    });
  }
  
  void _addNewCategory() async {
    final newCategory = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text('Nouvelle Catégorie'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Nom de la catégorie',
              hintText: 'Desserts, Boissons...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: Text('Ajouter'),
            ),
          ],
        );
      },
    );

    if (newCategory != null && newCategory.isNotEmpty) {
      setState(() {
        menuItems.add(MenuItem(
          name: '', 
          price: 0, 
          category: newCategory,
          image: null,
        ));
      });
    }
  }

  void _editCategory(String oldCategory) async {
    final newCategory = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController(text: oldCategory);
        return AlertDialog(
          title: Text('Modifier Catégorie'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Nouveau nom',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: Text('Enregistrer'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, '');
                _deleteCategory(oldCategory);
              },
              child: Text('Supprimer', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (newCategory != null && newCategory.isNotEmpty) {
      setState(() {
        for (var item in menuItems) {
          if (item.category == oldCategory) {
            item.category = newCategory;
          }
        }
      });
    }
  }

  void _deleteCategory(String category) {
    setState(() {
      menuItems.removeWhere((item) => item.category == category);
    });
  }

  void _removeItem(int index) {
    setState(() {
      menuItems.removeAt(index);
    });
  }
  
  Future<bool> _updateLieuMenuStatus() async {
    try {
      await _firestore.collection('lieux').doc(widget.lieuId).update({
        'disponibiliteMenu': 'disponible'
      });
      return true;
    } catch (e) {
      print('Exception lors de la mise à jour du statut du menu: $e');
      return false;
    }
  }
  
  Future<bool> _saveMenuToFirestore(Map<String, dynamic> menuData) async {
    try {
      await _firestore.collection('menus').add({
        ...menuData,
        'lieuId': widget.lieuId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      print('Exception lors de l\'enregistrement du menu: $e');
      return false;
    }
  }

  Future<void> _saveMenu() async {
    if (_menuNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez définir un nom pour le menu')),
      );
      return;
    }
    
    final validMenuItems = menuItems.where((item) => item.name.isNotEmpty).toList();
    
    if (validMenuItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez ajouter au moins un plat avec un nom au menu')),
      );
      return;
    }
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      List<File> imagesToUpload = [];
      Map<int, int> imageIndexMap = {}; 
      
      for (int i = 0; i < validMenuItems.length; i++) {
        if (validMenuItems[i].image != null) {
          imageIndexMap[imagesToUpload.length] = i;
          imagesToUpload.add(validMenuItems[i].image!);
        }
      }
      
      List<String> uploadedImageUrls = [];
      if (imagesToUpload.isNotEmpty) {
        try {
          uploadedImageUrls = await _cloudinaryService.uploadImages(imagesToUpload);
          
          for (int i = 0; i < uploadedImageUrls.length; i++) {
            int menuItemIndex = imageIndexMap[i]!;
            validMenuItems[menuItemIndex].imageUrl = uploadedImageUrls[i];
          }
        } catch (e) {
          print('Erreur lors de l\'upload des images: $e');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur lors de l\'upload des images. Vérifiez votre connexion internet.')),
          );
          setState(() {
            _isSaving = false;
          });
          return;
        }
      }
      
      final menuData = {
        'name': _menuNameController.text,
        'description': _menuDescriptionController.text,
        'items': validMenuItems.map((item) => item.toMap()).toList(),
      };
      
      final menuSuccess = await _saveMenuToFirestore(menuData);
      
      if (menuSuccess) {
        final statusSuccess = await _updateLieuMenuStatus();
        
        if (statusSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Menu enregistré avec succès')),
          );
          Navigator.pop(context, true); 
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Menu créé mais impossible de mettre à jour le statut du lieu')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la sauvegarde du menu')),
        );
      }
    } catch (e) {
      print('Exception lors de la sauvegarde du menu: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Une erreur est survenue: $e')),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }
}

class MenuItem {
  String name;
  double price;
  String category;
  String? description;
  File? image;
  String? imageUrl; 

  MenuItem({
    required this.name,
    required this.price,
    required this.category,
    this.description,
    this.image,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
      'description': description,
      'imageUrl': imageUrl, // Stocker l'URL Cloudinary, pas le chemin local
    };
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';


class MenuItem {
  String name;
  double price;
  String category;
  String? description;
  File? image;
  String? imageUrl;
  TextEditingController nameController;
  TextEditingController priceController;

  MenuItem({
    required this.name,
    required this.price,
    required this.category,
    this.description,
    this.image,
    this.imageUrl,
  }) : nameController = TextEditingController(text: name),
       priceController = TextEditingController(text: price.toString());
  
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
      'description': description,
      'imageUrl': imageUrl,
    };
  }

  void dispose() {
    nameController.dispose();
    priceController.dispose();
  }
}

class MenuEditorScreen extends StatefulWidget {
  final String lieuId;
  final String? menuId; 
  final Map<String, dynamic>? menuData; 
  
  const MenuEditorScreen(this.lieuId, {this.menuId, this.menuData, super.key});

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
  File? _menuImage;
  String? _menuImageUrl;
  bool _isUploadingImage = false;
  
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    
    if (widget.menuData != null) {
      _menuNameController.text = widget.menuData!['name'] ?? '';
      _menuDescriptionController.text = widget.menuData!['description'] ?? '';
      _menuImageUrl = widget.menuData!['menuImageUrl']; 
      
      final items = widget.menuData!['items'] as List<dynamic>?;
      if (items != null) {
        menuItems = items.map((item) => MenuItem(
          name: item['name'] ?? '',
          price: (item['price'] ?? 0).toDouble(),
          category: item['category'] ?? 'Non catégorisé',
          description: item['description'],
          imageUrl: item['imageUrl'],
        )).toList();
      }
    }
  }

  @override
  void dispose() {
    _menuNameController.dispose();
    _menuDescriptionController.dispose();
    for (var item in menuItems) {
      item.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.menuId != null ? 'Modifier le Menu' : 'Créer un Menu'),
        actions: [
          if (widget.menuId != null) 
            IconButton(
              icon: Icon(Icons.delete),
              onPressed: _isSaving ? null : _deleteMenu,
            ),
          IconButton(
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
            colors: isDarkMode 
              ? [theme.scaffoldBackgroundColor, theme.scaffoldBackgroundColor.withOpacity(0.8)]
              : [Colors.white, Color(0xFFF5F5F5)],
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
    final theme = Theme.of(context);
    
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
            SizedBox(height: 16),
            _buildMenuImageUploader(),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuImageUploader() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Image principale du menu',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withOpacity(0.8),
          ),
        ),
        SizedBox(height: 8),
        GestureDetector(
          onTap: _pickMenuImage,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDarkMode ? theme.colorScheme.surfaceContainerHighest : Colors.grey[200],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isDarkMode ? theme.dividerTheme.color! : Colors.grey[400]!),
              image: _menuImage != null
                  ? DecorationImage(
                      image: FileImage(_menuImage!),
                      fit: BoxFit.cover,
                    )
                  : _menuImageUrl != null
                      ? DecorationImage(
                          image: NetworkImage(_menuImageUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
            ),
            child: _isUploadingImage
                ? Center(child: CircularProgressIndicator())
                : _menuImage == null && _menuImageUrl == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo, size: 40, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                          SizedBox(height: 8),
                          Text(
                            'Ajouter une image', 
                            style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7))
                          ),
                        ],
                      )
                    : null,
          ),
        ),
        if (_menuImage != null || _menuImageUrl != null) ...[
          SizedBox(height: 8),
          TextButton(
            onPressed: _removeMenuImage,
            child: Text(
              'Supprimer l\'image',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildCategorySections() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final theme = Theme.of(context);
    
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
                        color: isDarkMode 
                          ? theme.colorScheme.primary.withOpacity(0.9)
                          : Colors.brown[700],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.edit, size: 20),
                  color: isDarkMode ? theme.colorScheme.onSurface.withOpacity(0.7) : null,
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
                      .map((item) => _buildMenuItemRow(item)),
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
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final theme = Theme.of(context);
    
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
                        color: isDarkMode ? theme.colorScheme.surfaceContainerHighest : Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                        image: menuItems[index].image != null
                          ? DecorationImage(
                              image: FileImage(menuItems[index].image!),
                              fit: BoxFit.cover,
                            )
                          : menuItems[index].imageUrl != null
                            ? DecorationImage(
                                image: NetworkImage(menuItems[index].imageUrl!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: menuItems[index].image == null && menuItems[index].imageUrl == null
                        ? Icon(
                            Icons.add_a_photo, 
                            color: isDarkMode 
                              ? theme.colorScheme.onSurface.withOpacity(0.5) 
                              : Colors.grey[500]
                          )
                        : null,
                    ),
                  ),
                  if (menuItems[index].image != null || menuItems[index].imageUrl != null)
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
                  controller: item.nameController,
                  decoration: InputDecoration(
                    hintText: 'Nom du plat',
                    border: InputBorder.none,
                    hintStyle: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  style: TextStyle(fontSize: 13),
                  onChanged: (value) => menuItems[index].name = value,
                ),
              ),
              SizedBox(width: 10),
              SizedBox(
                width: 80,
                child: TextField(
                  controller: item.priceController,
                  decoration: InputDecoration(
                    hintText: 'Prix',
                    border: InputBorder.none,
                    prefixText: 'cfa ',
                    hintStyle: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(fontSize: 13),
                  onChanged: (value) {
                    menuItems[index].price = double.tryParse(value) ?? 0;
                  },
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  color: isDarkMode ? theme.colorScheme.onSurface.withOpacity(0.7) : Colors.grey,
                ),
                onPressed: () => _removeItem(index),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddCategoryItemButton(String category) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: () => _addNewItem(category),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add, 
              size: 18, 
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
            SizedBox(width: 8),
            Text(
              'Ajouter un plat',
              style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddCategoryButton() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final theme = Theme.of(context);
    
    return Padding(
      padding: EdgeInsets.only(top: 16),
      child: ElevatedButton.icon(
        icon: Icon(Icons.category),
        label: Text('Ajouter une Catégorie'),
        style: ElevatedButton.styleFrom(
          backgroundColor: isDarkMode ? theme.colorScheme.primary : Colors.brown[600],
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
      menuItems[index].imageUrl = null; 
    });
  }
  
  void _addNewCategory() async {
    final theme = Theme.of(context);
    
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
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
              ),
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
    final theme = Theme.of(context);
    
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
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
              ),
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
      if (widget.menuId != null) {
        await _firestore.collection('menus').doc(widget.menuId).update({
          ...menuData,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore.collection('menus').add({
          ...menuData,
          'lieuId': widget.lieuId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return true;
    } catch (e) {
      print('Exception lors de l\'enregistrement du menu: $e');
      return false;
    }
  }
  
  Future<void> _pickMenuImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _menuImage = File(image.path);
        _menuImageUrl = null;
      });
    }
  }

  void _removeMenuImage() {
    setState(() {
      _menuImage = null;
      _menuImageUrl = null;
    });
  }
  
  Future<void> _saveMenu() async {
    if (_menuNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez définir un nom pour le menu')),
      );
      return;
    }
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      String? newMenuImageUrl;
      if (_menuImage != null) {
        setState(() => _isUploadingImage = true);
        try {
          final urls = await _cloudinaryService.uploadImages([_menuImage!]);
          if (urls.isNotEmpty) {
            newMenuImageUrl = urls.first;
          }
        } catch (e) {
          print('Erreur upload image menu: $e');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur lors de l\'upload de l\'image principale')),
          );
          setState(() {
            _isSaving = false;
            _isUploadingImage = false;
          });
          return;
        } finally {
          setState(() => _isUploadingImage = false);
        }
      }

      List<File> imagesToUpload = [];
      Map<int, int> imageIndexMap = {}; 
      
      for (int i = 0; i < menuItems.length; i++) {
        if (menuItems[i].image != null) {
          imageIndexMap[imagesToUpload.length] = i;
          imagesToUpload.add(menuItems[i].image!);
        }
      }
      
      List<String> uploadedImageUrls = [];
      if (imagesToUpload.isNotEmpty) {
        try {
          uploadedImageUrls = await _cloudinaryService.uploadImages(imagesToUpload);
          
          for (int i = 0; i < uploadedImageUrls.length; i++) {
            int menuItemIndex = imageIndexMap[i]!;
            menuItems[menuItemIndex].imageUrl = uploadedImageUrls[i];
          }
        } catch (e) {
          print('Erreur upload images items: $e');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur lors de l\'upload des images des plats')),
          );
          setState(() => _isSaving = false);
          return;
        }
      }
      
      final menuData = {
        'name': _menuNameController.text,
        'description': _menuDescriptionController.text,
        'menuImageUrl': newMenuImageUrl ?? _menuImageUrl, 
        'items': menuItems.map((item) => item.toMap()).toList(),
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
            SnackBar(content: Text('Menu créé mais statut du lieu non mis à jour')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la sauvegarde du menu')),
        );
      }
    } catch (e) {
      print('Exception sauvegarde menu: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Une erreur est survenue: $e')),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }
  
  Future<void> _deleteMenu() async {
    final theme = Theme.of(context);
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirmer la suppression'),
        content: Text('Voulez-vous vraiment supprimer ce menu? Cette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isSaving = true);
      
      try {
        await _firestore.collection('menus').doc(widget.menuId).delete();
        
        await _firestore.collection('lieux').doc(widget.lieuId).update({
          'disponibiliteMenu': 'indisponible'
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Menu supprimé avec succès')),
        );
        Navigator.pop(context, true);
      } catch (e) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la suppression: $e')),
        );
      }
    }
  }
}
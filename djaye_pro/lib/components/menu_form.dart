import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class MenuEditorScreen extends StatefulWidget {
  const MenuEditorScreen({super.key});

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Éditeur de Menu', style: TextStyle(fontWeight: FontWeight.w300)),
        centerTitle: true,
        elevation: 0,
        actions: [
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
                // Supprimer la catégorie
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

  void _saveMenu() {
    final menuData = {
      'name': _menuNameController.text,
      'description': _menuDescriptionController.text,
      'items': menuItems.map((item) => item.toMap()).toList(),
    };
    print(menuData); 
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Menu enregistré avec succès')),
    );
  }
}

class MenuItem {
  String name;
  double price;
  String category;
  String? description;
  File? image;

  MenuItem({
    required this.name,
    required this.price,
    required this.category,
    this.description,
    this.image,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
      'description': description,
      'image': image?.path,
    };
  }
}
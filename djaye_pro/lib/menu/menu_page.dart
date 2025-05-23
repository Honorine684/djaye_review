import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class MenuPreviewPage extends StatefulWidget {
  final String menuId;
  final bool isScannedMenu;
  
  const MenuPreviewPage({
    super.key, 
    required this.menuId, 
    this.isScannedMenu = false,
  });

  @override
  _MenuPreviewPageState createState() => _MenuPreviewPageState();
}

class _MenuPreviewPageState extends State<MenuPreviewPage> {
  String? selectedCategory;
  List<MenuItem> menuItems = [];
  Map<String, List<MenuItem>> categorizedItems = {};
  List<String> categories = [];
  String menuName = 'Menu';
  String menuDescription = '';
  String? menuImageUrl;
  bool isLoading = true;
  bool isVerifying = false;
  DateTime? scanDate;

  @override
  void initState() {
    super.initState();
    _loadMenuData();
  }

  Future<void> _loadMenuData() async {
    setState(() => isLoading = true);

    try {
      final docSnapshot = await FirebaseFirestore.instance
          .collection('menus')
          .doc(widget.menuId)
          .get();

      if (docSnapshot.exists) {
        final data = docSnapshot.data()!;
        
        setState(() {
          menuName = data['name'] ?? 'Menu';
          menuDescription = data['description'] ?? '';
          menuImageUrl = data['menuImageUrl'];
          
          if (widget.isScannedMenu) {
            scanDate = data['dateScan']?.toDate();
          }
        });

        if (widget.isScannedMenu) {
          // Traitement des menus scannés
          final plats = data['plats'] as Map? ?? {};
          menuItems = plats.entries.map((entry) {
            final plat = entry.value as Map;
            return MenuItem(
             // id: entry.key,
              name: plat['nom'] ?? 'Plat sans nom',
              price: (plat['prix'] as num?)?.toDouble() ?? 0,
              category: plat['categorie'] ?? 'Plat',
              description: null,
              imageUrl: null,
            );
          }).toList();
        } else {
          // Traitement des menus normaux
          final itemsList = data['items'] as List? ?? [];
          menuItems = itemsList.map((item) {
            return MenuItem.fromMap(item as Map<String, dynamic>);
          }).toList();
        }

        // Organisation par catégorie
        final categorySet = menuItems.map((item) => item.category).toSet();
        categories = categorySet.toList();
        
        if (categories.isNotEmpty) {
          selectedCategory = categories.first;
          categorizedItems = {};
          
          for (var category in categories) {
            categorizedItems[category] = menuItems
                .where((item) => item.category == category)
                .toList();
          }
        }
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement des données: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _verifyMenu() async {
    setState(() => isVerifying = true);
    
    try {
      await FirebaseFirestore.instance
          .collection('menus')
          .doc(widget.menuId)
          .update({
            'statut': 'verifie',
            'verifiedAt': FieldValue.serverTimestamp(),
          });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Menu vérifié avec succès')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la vérification: $e')),
      );
    } finally {
      setState(() => isVerifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isScannedMenu ? 'Menu Scanné' : 'Menu'),
        actions: [
          if (widget.isScannedMenu)
            IconButton(
              icon: isVerifying 
                  ? CircularProgressIndicator(color: Colors.white)
                  : Icon(Icons.verified, color: Colors.white),
              onPressed: _verifyMenu,
            ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDarkMode
              ? LinearGradient(
                  colors: [
                    Color(0xFF1A1625),
                    Color(0xFF0F0B16),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                )
              : LinearGradient(
                  colors: [
                    Color(0xFFF5F5F5),
                    Color(0xFFE0E0E0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
        ),
        child: isLoading
            ? Center(child: CircularProgressIndicator(color: theme.colorScheme.primary))
            : _buildMenuContent(theme, isDarkMode),
      ),
    );
  }

  Widget _buildMenuContent(ThemeData theme, bool isDarkMode) {
    return CustomScrollView(
      slivers: [
        // Header avec image et infos
        SliverToBoxAdapter(
          child: Column(
            children: [
              if (menuImageUrl != null)
                CachedNetworkImage(
                  imageUrl: menuImageUrl!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    height: 200,
                    color: theme.colorScheme.surface.withOpacity(0.2),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    height: 200,
                    color: theme.colorScheme.surface.withOpacity(0.2),
                    child: Icon(Icons.restaurant, size: 60),
                  ),
                ),
              
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      menuName,
                      style: TextStyle(
                        fontFamily: 'Playfair Display',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    if (menuDescription.isNotEmpty)
                      Text(
                        menuDescription,
                        style: TextStyle(
                          fontSize: 16,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    if (widget.isScannedMenu && scanDate != null)
                      Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Scanné le ${DateFormat('dd/MM/yyyy').format(scanDate!)}',
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        // Sélecteur de catégories (si plusieurs catégories)
        if (categories.length > 1)
          SliverToBoxAdapter(
            child: Container(
              height: 60,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                itemBuilder: (_, index) {
                  final category = categories[index];
                  final isSelected = category == selectedCategory;
                  
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: ChoiceChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: (_) => setState(() => selectedCategory = category),
                      selectedColor: theme.colorScheme.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        
        // Liste des plats
        if (menuItems.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Text(
                'Aucun plat disponible',
                style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7)),
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, index) {
                final items = selectedCategory != null 
                    ? categorizedItems[selectedCategory] ?? []
                    : menuItems;
                
                if (index >= items.length) return null;
                
                final item = items[index];
                return _buildMenuItem(item, theme, isDarkMode);
              },
              childCount: selectedCategory != null 
                  ? (categorizedItems[selectedCategory]?.length ?? 0)
                  : menuItems.length,
            ),
          ),
      ],
    );
  }

  Widget _buildMenuItem(MenuItem item, ThemeData theme, bool isDarkMode) {
    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR', 
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    return Card(
      margin: EdgeInsets.all(8),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
            CachedNetworkImage(
              imageUrl: item.imageUrl!,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                height: 150,
                color: theme.colorScheme.surface.withOpacity(0.2),
              ),
              errorWidget: (_, __, ___) => Container(
                height: 150,
                color: theme.colorScheme.surface.withOpacity(0.2),
                child: Icon(Icons.fastfood, size: 40),
              ),
            ),
          
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      currencyFormat.format(item.price),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                
                if (item.description != null && item.description!.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      item.description!,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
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
}
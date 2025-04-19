import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class MenuPreviewPage extends StatefulWidget {
  final String menuId;
  
  const MenuPreviewPage({Key? key, required this.menuId}) : super(key: key);

  @override
  _MenuPreviewPageState createState() => _MenuPreviewPageState();
}

class _MenuPreviewPageState extends State<MenuPreviewPage> {
  String selectedCategory = 'Entrées';
  List<MenuItem> menuItems = [];
  Map<String, List<MenuItem>> categorizedItems = {};
  List<String> categories = [];
  String menuName = '';
  String menuDescription = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMenuData();
  }

  Future<void> _loadMenuData() async {
    setState(() {
      isLoading = true;
    });

    try {
      final docSnapshot = await FirebaseFirestore.instance
          .collection('menus')
          .doc(widget.menuId)
          .get();

      if (docSnapshot.exists) {
        final data = docSnapshot.data() as Map<String, dynamic>;
        
        setState(() {
          menuName = data['name'] ?? 'Menu';
          menuDescription = data['description'] ?? '';
        });

        if (data.containsKey('items') && data['items'] is List) {
          final List<dynamic> itemsList = data['items'];
          
          menuItems = itemsList
              .map((item) => MenuItem.fromMap(item as Map<String, dynamic>))
              .toList();

          final Set<String> categorySet = 
              menuItems.map((item) => item.category).toSet();
          categories = categorySet.toList();
          
          if (categories.isNotEmpty) {
            selectedCategory = categories.first;
          }

          for (var category in categories) {
            categorizedItems[category] = menuItems
                .where((item) => item.category == category)
                .toList();
          }
        }
      }
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1E3A54),
              Color(0xFF0D1B2A),
            ],
          ),
        ),
        child: isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: Colors.amber,
                ),
              )
            : SafeArea(
                child: Column(
                  children: [
                    _buildHeader(),
                    if (categories.isNotEmpty) _buildCategorySelector(),
                    Expanded(
                      child: _buildMenuItems(),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.amber.withOpacity(0.3),
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          Text(
            menuName,
            style: TextStyle(
              fontFamily: 'Playfair Display',
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1.2,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          if (menuDescription.isNotEmpty)
            Text(
              menuDescription,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 16,
                fontStyle: FontStyle.italic,
                color: Colors.amber.shade200,
              ),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category == selectedCategory;
          
          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = category;
              });
            },
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              padding: EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: isSelected ? Colors.amber : Colors.transparent,
                border: Border.all(
                  color: isSelected ? Colors.amber : Colors.amber.withOpacity(0.6),
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(
                  category,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

 Widget _buildMenuItems() {
  if (menuItems.isEmpty) {
    return Center(
      child: Text(
        'Aucun plat disponible dans ce menu',
        style: TextStyle(color: Colors.white70),
      ),
    );
  }

  Map<String, List<MenuItem>> groupedItems = {};
  for (var item in menuItems) {
    groupedItems.putIfAbsent(item.category, () => []).add(item);
  }

  return ListView(
    padding: EdgeInsets.all(16),
    children: groupedItems.entries.map((entry) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.key, 
            style: TextStyle(
              fontFamily: 'Playfair Display',
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.amber,
            ),
          ),
          SizedBox(height: 12),
          ...entry.value.map((item) => _buildMenuItem(item)).toList(),
          SizedBox(height: 24),
        ],
      );
    }).toList(),
  );
}


  Widget _buildMenuItem(MenuItem item) {
    final currencyFormat = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );

    final formattedPrice = currencyFormat.format(item.price);

    return Container(
      margin: EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withOpacity(0.1),
        border: Border.all(
          color: Colors.amber.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
            CachedNetworkImage(
              imageUrl: item.imageUrl!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                height: 200,
                color: Colors.black26,
                child: Center(
                  child: CircularProgressIndicator(
                    color: Colors.amber,
                  ),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                height: 200,
                width: double.infinity,
                color: Colors.black26,
                child: Icon(
                  Icons.restaurant,
                  size: 60,
                  color: Colors.amber.withOpacity(0.7),
                ),
              ),
            ),
          
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: TextStyle(
                          fontFamily: 'Playfair Display',
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.amber,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        formattedPrice,
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.description != null && item.description!.isNotEmpty) ...[
                  SizedBox(height: 8),
                  Text(
                    item.description!,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:djaye_pro/menu/menu_form.dart';
import 'package:djaye_pro/menu/menu_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';


class MenuListByLocationPage extends StatefulWidget {
  final String lieuId;
  final String? lieuName; 

  const MenuListByLocationPage({
    Key? key, 
    required this.lieuId,
    this.lieuName,
  }) : super(key: key);

  @override
  _MenuListByLocationPageState createState() => _MenuListByLocationPageState();
}

class _MenuListByLocationPageState extends State<MenuListByLocationPage> {
  String? locationName;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.lieuName == null) {
      _fetchLocationName();
    } else {
      locationName = widget.lieuName;
      isLoading = false;
    }
  }

  Future<void> _fetchLocationName() async {
    try {
      final lieuDoc = await FirebaseFirestore.instance
          .collection('lieux')
          .doc(widget.lieuId)
          .get();
      
      if (lieuDoc.exists) {
        setState(() {
          locationName = lieuDoc.data()?['name'] ?? 'Lieu sans nom';
          isLoading = false;
        });
      } else {
        setState(() {
          locationName = 'Lieu inconnu';
          isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors de la récupération du nom du lieu: $e');
      setState(() {
        locationName = 'Lieu';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isLoading ? 'Chargement...' : 'Menus - ${locationName ?? ""}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: Color(0xFF1E3A54),
        elevation: 0,
      ),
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
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('menus')
              .where('lieuId', isEqualTo: widget.lieuId)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: Colors.amber),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Une erreur est survenue',
                  style: TextStyle(color: Colors.white70),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.restaurant_menu,
                      size: 80,
                      color: Colors.amber.withOpacity(0.7),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Aucun menu disponible pour ce lieu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                      ),
                    ),
                    SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                         Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MenuEditorScreen(widget.lieuId), 
        ),
      );
                      },
                      icon: Icon(Icons.add),
                      label: Text('Créer un menu'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber,
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        textStyle: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            final menuDocs = snapshot.data!.docs;

            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${menuDocs.length} menu${menuDocs.length > 1 ? 's' : ''} disponible${menuDocs.length > 1 ? 's' : ''}',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                
                    ],
                  ),
                ),
                
                Expanded(
                  child: GridView.builder(
                    padding: EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.8,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: menuDocs.length,
                    itemBuilder: (context, index) {
                      final menuData = menuDocs[index].data() as Map<String, dynamic>;
                      final menuId = menuDocs[index].id;
                      
                      return _buildMenuCard(context, menuData, menuId);
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
           Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MenuEditorScreen(widget.lieuId), 
        ),
      );
        },
        backgroundColor: Colors.amber,
        tooltip: 'Créer un nouveau menu',
        child: Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, Map<String, dynamic> menuData, String menuId) {
    final menuName = menuData['name'] ?? 'Menu sans nom';
    final menuDescription = menuData['description'] ?? '';
    
    int itemCount = 0;
    Set<String> categories = {};
    
    if (menuData.containsKey('items') && menuData['items'] is List) {
      final items = menuData['items'] as List;
      itemCount = items.length;
      
      for (var item in items) {
        if (item is Map && item.containsKey('category')) {
          categories.add(item['category']);
        }
      }
    }
    
    if (menuData.containsKey('items') && menuData['items'] is List) {
      final items = menuData['items'] as List;
      for (var item in items) {
        if (item is Map && item.containsKey('imageUrl') && item['imageUrl'] != null) {
          break;
        }
      }
    }

    String formattedDate = '';
    if (menuData.containsKey('createdAt') && menuData['createdAt'] != null) {
      try {
        final timestamp = menuData['createdAt'] as Timestamp;
        final dateFormat = DateFormat('dd/MM/yyyy');
        formattedDate = dateFormat.format(timestamp.toDate());
      } catch (e) {
        formattedDate = '';
      }
    }

return InkWell(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MenuPreviewPage(menuId: menuId),
      ),
    );
  },
  child: Container(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.of(context).size.height * 0.5,
    ),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.1),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: Colors.amber.withOpacity(0.3),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.3),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: (menuData['menuImageUrl'] != null && menuData['menuImageUrl'].isNotEmpty)
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: menuData['menuImageUrl'], 
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.black26,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Colors.amber,
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.black26,
                            child: Icon(
                              Icons.restaurant_menu,
                              size: 40,
                              color: Colors.amber.withOpacity(0.7),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            height: 60,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.7),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Container(
                      color: Colors.black26,
                      child: Center(
                        child: Icon(
                          Icons.restaurant_menu,
                          size: 40,
                          color: Colors.amber.withOpacity(0.7),
                        ),
                      ),
                    ),
            ),
            // Bouton d'édition positionné en haut à droite de l'image
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context, 
                    MaterialPageRoute(
                      builder: (context) => MenuEditorScreen(
                        widget.lieuId,
                        menuId: menuId, 
                        menuData: menuData,
                      )
                    )
                  );
                },
                child: Container(
                  width: 35,
                  height: 35,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: Icon(
                    Icons.edit,
                    size: 18,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ],
        ),
        
        // Partie texte simplifiée
        Padding(
          padding: EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                menuName,
                style: TextStyle(
                  fontFamily: 'Playfair Display',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              
              if (menuDescription.isNotEmpty) ...[
                SizedBox(height: 4),
                Text(
                  menuDescription,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              
              SizedBox(height: 8),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$itemCount plat${itemCount > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.amber,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  
                  if (formattedDate.isNotEmpty)
                    Text(
                      formattedDate,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  ),
);
  }
}
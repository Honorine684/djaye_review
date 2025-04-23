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
    super.key, 
    required this.lieuId,
    this.lieuName,
  });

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
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isLoading ? 'Chargement...' : 'Menus - ${locationName ?? ""}',
          style: TextStyle(
            fontFamily: 'Playfair Display',
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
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
                child: CircularProgressIndicator(color: theme.colorScheme.primary),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 60,
                      color: theme.colorScheme.error,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Une erreur est survenue',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Impossible de charger les menus',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyState(context, theme);
            }

            final menuDocs = snapshot.data!.docs;

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${menuDocs.length} menu${menuDocs.length > 1 ? 's' : ''} disponible${menuDocs.length > 1 ? 's' : ''}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                        _buildSortButton(context, theme),
                      ],
                    ),
                  ),
                ),
                
                SliverPadding(
                  padding: EdgeInsets.all(16),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.75,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 20,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final menuData = menuDocs[index].data() as Map<String, dynamic>;
                        final menuId = menuDocs[index].id;
                        
                        return _buildMenuCard(context, menuData, menuId, theme, isDarkMode);
                      },
                      childCount: menuDocs.length,
                    ),
                  ),
                ),
                
                SliverToBoxAdapter(
                  child: SizedBox(height: 80), // Pour éviter que le FAB cache des éléments
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MenuEditorScreen(widget.lieuId), 
            ),
          );
        },
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        label: Text('Nouveau menu'),
        icon: Icon(Icons.add),
        elevation: 4,
      ),
    );
  }

  Widget _buildSortButton(BuildContext context, ThemeData theme) {
    return OutlinedButton.icon(
      onPressed: () {
        // Implémentation du tri à ajouter
        showModalBottomSheet(
          context: context,
          builder: (context) => Container(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Trier par',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 16),
                ListTile(
                  leading: Icon(Icons.calendar_today),
                  title: Text('Date (récent à ancien)'),
                  onTap: () => Navigator.pop(context),
                ),
                ListTile(
                  leading: Icon(Icons.sort_by_alpha),
                  title: Text('Alphabétique'),
                  onTap: () => Navigator.pop(context),
                ),
                ListTile(
                  leading: Icon(Icons.format_list_numbered),
                  title: Text('Nombre de plats'),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        );
      },
      icon: Icon(
        Icons.sort,
        size: 16,
      ),
      label: Text('Trier'),
      style: OutlinedButton.styleFrom(
        side: BorderSide(
          color: theme.colorScheme.primary.withOpacity(0.5),
        ),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.restaurant_menu,
              size: 60,
              color: theme.colorScheme.primary,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Aucun menu disponible',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Créez votre premier menu pour ce lieu',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
              fontSize: 16,
            ),
          ),
          SizedBox(height: 32),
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
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              textStyle: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, Map<String, dynamic> menuData, String menuId, ThemeData theme, bool isDarkMode) {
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

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MenuPreviewPage(menuId: menuId),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: isDarkMode 
              ? theme.colorScheme.surface.withOpacity(0.8)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isDarkMode 
                  ? Colors.black.withOpacity(0.3)
                  : Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMenuImage(menuData, theme, isDarkMode),
            
            Expanded(
              child: Padding(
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
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    
                    if (menuDescription.isNotEmpty) ...[
                      SizedBox(height: 4),
                      Text(
                        menuDescription,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    
                    Spacer(),
                    
                    _buildMenuCardFooter(itemCount, formattedDate, theme),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuImage(Map<String, dynamic> menuData, ThemeData theme, bool isDarkMode) {
    return Stack(
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: (menuData['menuImageUrl'] != null && menuData['menuImageUrl'].isNotEmpty)
              ? CachedNetworkImage(
                  imageUrl: menuData['menuImageUrl'], 
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: isDarkMode 
                        ? theme.colorScheme.surfaceContainerHighest.withOpacity(0.3)
                        : theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: theme.colorScheme.primary,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: isDarkMode 
                        ? Colors.black12
                        : theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
                    child: Center(
                      child: Icon(
                        Icons.restaurant_menu,
                        size: 40,
                        color: theme.colorScheme.primary.withOpacity(0.7),
                      ),
                    ),
                  ),
                )
              : Container(
                  color: isDarkMode 
                      ? theme.colorScheme.surfaceContainerHighest.withOpacity(0.3)
                      : theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
                  child: Center(
                    child: Icon(
                      Icons.restaurant_menu,
                      size: 40,
                      color: theme.colorScheme.primary.withOpacity(0.7),
                    ),
                  ),
                ),
        ),
        
        // Bouton d'édition
        Positioned(
          top: 8,
          right: 8,
          child: _buildEditButton(menuData, theme, isDarkMode),
        ),
      ],
    );
  }

  Widget _buildEditButton(Map<String, dynamic> menuData, ThemeData theme, bool isDarkMode) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context, 
            MaterialPageRoute(
              builder: (context) => MenuEditorScreen(
                widget.lieuId,
                menuId: menuData['id'], 
                menuData: menuData,
              )
            )
          );
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDarkMode 
                ? Colors.black54
                : Colors.white.withOpacity(0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            Icons.edit,
            size: 20,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCardFooter(int itemCount, String formattedDate, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$itemCount plat${itemCount > 1 ? 's' : ''}',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        
        if (formattedDate.isNotEmpty)
          Text(
            formattedDate,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
      ],
    );
  }
}
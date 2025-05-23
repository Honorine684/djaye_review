import 'package:djaye_pro/add_lieu/choice_menu_save.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:djaye_pro/menu/menu_form.dart';
import 'package:djaye_pro/menu/menu_page.dart';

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
      }
    } catch (e) {
      setState(() {
        locationName = 'Lieu';
        isLoading = false;
      });
    }
  }

 Future<void> _deleteMenu(String menuId) async {
  if (!mounted) return; // Vérifie si le widget est toujours dans l'arborescence

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Confirmer la suppression'),
      content: const Text('Voulez-vous vraiment supprimer ce menu ?'),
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

  if (confirmed == true && mounted) { 
    try {
      await FirebaseFirestore.instance.collection('menus').doc(menuId).delete();
      
      if (mounted) { 
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Menu supprimé avec succès'),backgroundColor: Colors.green,),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la suppression: $e')),
        );
      }
    }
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
          style: const TextStyle(
            fontFamily: 'Playfair Display',
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('menus')
            .where('lieuId', isEqualTo: widget.lieuId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState(context);
          }

          // Séparer les menus manuels et scannés
          final allMenus = snapshot.data!.docs;
final manualMenus = allMenus.where((doc) => !(doc.data() as Map<String, dynamic>).containsKey('plats')).toList();
final scannedMenus = allMenus.where((doc) => (doc.data() as Map<String, dynamic>).containsKey('plats')).toList();

          return CustomScrollView(
            slivers: [
              // Section des menus manuels
              if (manualMenus.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Menus créés (${manualMenus.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.75,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildManualMenuCard(
                        context, 
                        manualMenus[index].data() as Map<String, dynamic>, 
                        manualMenus[index].id,
                        theme,
                        isDarkMode,
                      ),
                      childCount: manualMenus.length,
                    ),
                  ),
                ),
              ],

              // Section des menus scannés
              if (scannedMenus.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Menus scannés (${scannedMenus.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.75,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildScannedMenuCard(
                        context, 
                        scannedMenus[index].data() as Map<String, dynamic>, 
                        scannedMenus[index].id,
                        theme,
                        isDarkMode,
                      ),
                      childCount: scannedMenus.length,
                    ),
                  ),
                ),
              ],

              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MenuChoicePage(lieuId: widget.lieuId),
          ),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildManualMenuCard(
    BuildContext context,
    Map<String, dynamic> menuData,
    String menuId,
    ThemeData theme,
    bool isDarkMode,
  ) {
    final itemCount = (menuData['items'] as List?)?.length ?? 0;
    final createdAt = menuData['createdAt']?.toDate();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MenuPreviewPage(
              menuId: menuId,
              isScannedMenu: false,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image du menu
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: menuData['menuImageUrl'] != null
                    ? CachedNetworkImage(
                        imageUrl: menuData['menuImageUrl'],
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                          child: const Icon(Icons.restaurant_menu),
                        ),
                      )
                    : Container(
                        color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                        child: const Center(
                          child: Icon(Icons.restaurant_menu, size: 40),
                        ),
                      ),
              ),
            ),

            // Contenu texte
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menuData['name'] ?? 'Menu sans nom',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                     /* Chip(
                        label: Text('$itemCount plat${itemCount > 1 ? 's' : ''}'),
                        backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                        labelStyle: TextStyle(
                          color: theme.colorScheme.primary,
                        ),
                      )*/
                      if (createdAt != null)
                        Text(
                          DateFormat('dd/MM/yy').format(createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Boutons d'actions
            ButtonBar(
              alignment: MainAxisAlignment.spaceBetween,
              buttonPadding: EdgeInsets.zero,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: () => _editMenu(context, menuId, menuData),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20),
                  onPressed: () => _deleteMenu(menuId),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannedMenuCard(
    BuildContext context,
    Map<String, dynamic> menuData,
    String menuId,
    ThemeData theme,
    bool isDarkMode,
  ) {
    //final itemCount = menuData['nombrePlats'] ?? 0;
    final scanDate = menuData['dateScan']?.toDate();
    final isVerified = menuData['statut'] == 'verifie';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MenuPreviewPage(
              menuId: menuId,
              isScannedMenu: true,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image du menu
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: menuData['menuImageUrl'] != null
                    ? CachedNetworkImage(
                        imageUrl: menuData['menuImageUrl'],
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                          child: const Icon(Icons.restaurant_menu),
                        ),
                      )
                    : Container(
                        color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                        child: const Center(
                          child: Icon(Icons.restaurant_menu, size: 40),
                        ),
                      ),
              ),
            ),

            // Contenu texte
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Menu scanné',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      /*Chip(
                        label: Text('$itemCount plat${itemCount > 1 ? 's' : ''}'),
                        backgroundColor: isVerified 
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1),
                        labelStyle: TextStyle(
                          color: isVerified ? Colors.green : Colors.orange,
                        ),
                      ),*/
                      if (scanDate != null)
                        Text(
                          DateFormat('dd/MM/yy').format(scanDate),
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Bouton de vérification
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  /*if (!isVerified)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.verified, size: 18),
                      label: const Text(''),
                      onPressed: () => _verifyMenu(menuId),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                      ),
                    )
                  else
                    Chip(
                      label: const Text('Vérifié'),
                      backgroundColor: Colors.green.withOpacity(0.1),
                      labelStyle: const TextStyle(color: Colors.green),
                      avatar: const Icon(Icons.check, size: 18, color: Colors.green),
                    ),*/
                    IconButton(
                  icon: const Icon(Icons.delete, size: 20),
                  onPressed: () => _deleteMenu(menuId),
                ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editMenu(
    BuildContext context,
    String menuId,
    Map<String, dynamic> menuData,
  ) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MenuEditorScreen(
          widget.lieuId,
          menuId: menuId,
          menuData: menuData,
        ),
      ),
    );

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Menu mis à jour avec succès'),backgroundColor: Colors.green,),
      );
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant_menu,
            size: 60,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucun menu disponible',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Commencez par créer votre premier menu'),
        ],
      ),
    );
  }
}
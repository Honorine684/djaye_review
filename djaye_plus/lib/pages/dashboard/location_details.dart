import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class LocationDetailScreen extends StatefulWidget {
  final Map<String, dynamic> location;

  const LocationDetailScreen({super.key, required this.location});

  @override
  State<LocationDetailScreen> createState() => _LocationDetailScreenState();
}

class _LocationDetailScreenState extends State<LocationDetailScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  bool _shouldShowPriceRange() {
    final categoriesWithRange = [
      'Bar & Lounge',
      'Boutique',
      'Restaurant',
      'Café',
      'Hôtel'
    ];

    final category = widget.location['categorieNom']?.toString() ?? '';
    return categoriesWithRange
        .any((c) => category.toLowerCase().contains(c.toLowerCase()));
  }

  @override
  Widget build(BuildContext context) {
    final imageUrls = List<String>.from(widget.location['images'] ?? []);
    final primaryColor = Theme.of(context).colorScheme.primary;
    final showPriceRange = _shouldShowPriceRange();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: _buildImageSlider(imageUrls),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(20),
              child: _buildImageIndicator(imageUrls),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 80),
            sliver: SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.location['nom'] ?? 'Nom inconnu',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    Row(
                      children: [
                        Icon(Icons.category, size: 16, color: primaryColor),
                        const SizedBox(width: 4),
                        Text(
                          widget.location['categorieNom'] ??
                              'Catégorie inconnue',
                          style: TextStyle(color: primaryColor),
                        ),
                        const SizedBox(width: 16),
                        Icon(Icons.location_on, size: 16, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.location['ville'] ?? 'Ville inconnue'}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    (showPriceRange &&
                            (widget.location['prixMinimum'] != null ||
                                widget.location['prixMaximum'] != null))
                        ? _buildPriceRangeCard()
                        : (widget.location['prixEntree'] != null
                            ? _buildInfoCard(
                                icon: Icons.attach_money,
                                title: 'Prix d\'entrée',
                                value: widget.location['prixEntree'] > 0
                                    ? '${widget.location['prixEntree']} FCFA'
                                    : 'Gratuit',
                              )
                            : const SizedBox.shrink()),
                    _buildInfoCard(
                      icon: Icons.access_time,
                      title: 'Horaires',
                      value:
                          widget.location['heureOuverture'] ?? 'Non spécifié',
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.location['description'] ??
                          'Aucune description disponible',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[700],
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Section Équipements
                    if ((widget.location['equipements'] as List?)?.isNotEmpty ??
                        false)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Équipements disponibles',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: (widget.location['equipements'] as List)
                                .map((facility) => Chip(
                                      label: Text(facility.toString()),
                                      backgroundColor:
                                          primaryColor.withOpacity(0.1),
                                      labelStyle:
                                          TextStyle(color: primaryColor),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    
                    // Nouvelle section Tags
                    if ((widget.location['tags'] as List?)?.isNotEmpty ?? false)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          const Text(
                            'Tags',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: (widget.location['tags'] as List)
                                .map((tag) => Chip(
                                      label: Text(tag.toString()),
                                      backgroundColor:
                                          primaryColor.withOpacity(0.1),
                                      labelStyle:
                                          TextStyle(color: primaryColor),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: widget.location['etat'] == 'partenaire'
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _togglePartnership(),
              icon: const Icon(Icons.shield_moon),
              label: const Text('Mettre en partenariat'),
              backgroundColor: primaryColor,
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildPriceRangeCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.attach_money,
                    color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 15),
                const Text(
                  'Fourchette de prix',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildPriceRangeItem('Minimum:', widget.location['prixMinimum']),
            _buildPriceRangeItem('Maximum:', widget.location['prixMaximum']),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRangeItem(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const SizedBox(width: 40),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            (value == null || value == 0) ? 'Gratuit' : '$value FCFA',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSlider(List<String> imageUrls) {
    if (imageUrls.isEmpty) {
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: Icon(Icons.image, size: 100, color: Colors.grey),
        ),
      );
    }

    return PageView.builder(
      controller: _pageController,
      itemCount: imageUrls.length,
      onPageChanged: (index) {
        setState(() {
          _currentPage = index;
        });
      },
      itemBuilder: (context, index) {
        return CachedNetworkImage(
          imageUrl: imageUrls[index],
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            color: Colors.grey[200],
            child: const Center(child: CircularProgressIndicator()),
          ),
          errorWidget: (context, url, error) => const Icon(Icons.error),
        );
      },
    );
  }

  Widget _buildImageIndicator(List<String> imageUrls) {
    if (imageUrls.isEmpty || imageUrls.length == 1) {
      return const SizedBox();
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      color: Colors.black.withOpacity(0.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(imageUrls.length, (index) {
          return Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _currentPage == index
                  ? Colors.white
                  : Colors.white.withOpacity(0.5),
            ),
          );
        }),
      ),
    );
  }

  Future<void> _togglePartnership() async {}

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: Card(
        margin: const EdgeInsets.only(bottom: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      softWrap: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
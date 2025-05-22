import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class LocationDetailScreen extends StatefulWidget {
  final Map<String, dynamic> location;

  const LocationDetailScreen({super.key, required this.location});

  @override
  State<LocationDetailScreen> createState() => _LocationDetailScreenState();
}

class _LocationDetailScreenState extends State<LocationDetailScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late final List<ChewieController> _chewieControllers = [];
  bool _isVideoInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeVideos();
  }

  Future<void> _initializeVideos() async {
    final videoUrls = List<String>.from(widget.location['videos'] ?? []);
    
    for (var url in videoUrls) {
      try {
        final videoController = VideoPlayerController.network(url);
        await videoController.initialize();
        
        _chewieControllers.add(ChewieController(
          videoPlayerController: videoController,
          autoPlay: false,
          looping: false,
          allowFullScreen: true,
          aspectRatio: videoController.value.aspectRatio,
          placeholder: Container(color: Colors.grey),
        ));
      } catch (e) {
        print('Erreur lors de l\'initialisation de la vidéo: $e');
      }
    }

    if (mounted) {
      setState(() {
        _isVideoInitialized = true;
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (var controller in _chewieControllers) {
      controller.dispose();
    }
    super.dispose();
  }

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
    final videoUrls = List<String>.from(widget.location['videos'] ?? []);
    final primaryColor = Theme.of(context).colorScheme.primary;
    final showPriceRange = _shouldShowPriceRange();
    final allMedia = [...imageUrls, ...videoUrls]; 
    
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: _buildMediaSlider(allMedia),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(20),
              child: _buildMediaIndicator(allMedia),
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
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Icon(Icons.category, size: 16, color: primaryColor),
                        const SizedBox(width: 4),
                        Text(
                          widget.location['categorieNom'] ?? 'Catégorie inconnue',
                          style: TextStyle(color: primaryColor),
                        ),
                        const SizedBox(width: 16),
                        Icon(Icons.location_on, size: 16, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          widget.location['ville'] ?? 'Ville inconnue',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    if (widget.location['numeroTelephone'] != null && 
                        widget.location['numeroTelephone'].toString().isNotEmpty)
                      _buildInfoCard(
                        icon: Icons.phone,
                        title: 'Téléphone',
                        value: widget.location['numeroTelephone'].toString(),
                      ),

                    if (widget.location['adresse'] != null && 
                        widget.location['adresse'].toString().isNotEmpty)
                      _buildInfoCard(
                        icon: Icons.location_on,
                        title: 'Adresse',
                        value: widget.location['adresse'].toString(),
                      ),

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
                      value: widget.location['heureOuverture'] ?? 'Non spécifié',
                    ),

                    if (widget.location['disponibiliteMenu'] != null)
                      _buildInfoCard(
                        icon: Icons.restaurant_menu,
                        title: 'Menu',
                        value: widget.location['disponibiliteMenu'].toString(),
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
                      widget.location['description'] ?? 'Aucune description disponible',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[700],
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    if ((widget.location['equipements'] as List?)?.isNotEmpty ?? false)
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
                                      backgroundColor: primaryColor.withOpacity(0.1),
                                      labelStyle: TextStyle(color: primaryColor),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    
                    if ((widget.location['tags'] as List?)?.isNotEmpty ?? false)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                                      backgroundColor: primaryColor.withOpacity(0.1),
                                      labelStyle: TextStyle(color: primaryColor),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),

                    if (videoUrls.isNotEmpty) ...[
                      const Text(
                        'Vidéos',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildVideoList(videoUrls),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaSlider(List<String> allMedia) {
    if (allMedia.isEmpty) {
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: Icon(Icons.image, size: 100, color: Colors.grey),
        ),
      );
    }

    return PageView.builder(
      controller: _pageController,
      itemCount: allMedia.length,
      onPageChanged: (index) {
        setState(() {
          _currentPage = index;
        });
      },
      itemBuilder: (context, index) {
        final imageCount = widget.location['images']?.length ?? 0;
        final isVideo = index >= imageCount;

        if (isVideo) {
          final videoIndex = (index - imageCount).toInt();
          if (_isVideoInitialized && 
              videoIndex >= 0 &&
              videoIndex < _chewieControllers.length) {
            return Chewie(controller: _chewieControllers[videoIndex]);
          } else {
            return Container(
              color: Colors.grey[200],
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.videocam_off, size: 50, color: Colors.grey),
                  const SizedBox(height: 10),
                  Text(
                    _isVideoInitialized ? 'Vidéo non disponible' : 'Chargement de la vidéo...',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  if (!_isVideoInitialized) 
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            );
          }
        } else {
          final url = allMedia[index];
          return CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: Colors.grey[200],
              child: const Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (context, url, error) => Container(
              color: Colors.grey[200],
              child: const Center(
                child: Icon(Icons.broken_image, size: 50, color: Colors.red),
              ),
            ),
          );
        }
      },
    );
  }

  Widget _buildMediaIndicator(List<String> allMedia) {
    if (allMedia.isEmpty || allMedia.length == 1) {
      return const SizedBox();
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      color: Colors.black.withOpacity(0.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(allMedia.length, (index) {
          final isVideo = index >= (widget.location['images']?.length ?? 0);
          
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
            child: isVideo
                ? Icon(
                    Icons.videocam, 
                    size: 6, 
                    color: _currentPage == index 
                        ? Colors.blue 
                        : Colors.blue.withOpacity(0.5)
                  )
                : null,
          );
        }),
      ),
    );
  }

  Widget _buildVideoList(List<String> videoUrls) {
    if (!_isVideoInitialized) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_chewieControllers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Aucune vidéo disponible'),
        ),
      );
    }

    return Column(
      children: _chewieControllers.asMap().entries.map((entry) {
        final index = entry.key;
        final controller = entry.value;
        
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Chewie(controller: controller),
            ),
          ),
        );
      }).toList(),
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
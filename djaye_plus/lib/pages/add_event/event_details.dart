import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';

class EventDetailsPage extends StatefulWidget {
  final Map<String, dynamic> event;

  const EventDetailsPage({super.key, required this.event});

  @override
  State<EventDetailsPage> createState() => _EventDetailsPageState();
}

class _EventDetailsPageState extends State<EventDetailsPage> {
  late List<VideoPlayerController?> _videoControllers;
  late List<bool> _isVideoPlaying;

  @override
  void initState() {
    super.initState();
    final videoUrls = List<String>.from(widget.event['videos'] ?? []);
    _videoControllers = List<VideoPlayerController?>.filled(videoUrls.length, null);
    _isVideoPlaying = List<bool>.filled(videoUrls.length, false);
    
    // Initialise les contrôleurs vidéo
    for (int i = 0; i < videoUrls.length; i++) {
      _initializeVideoController(i, videoUrls[i]);
    }
  }

  Future<void> _initializeVideoController(int index, String videoUrl) async {
    try {
      final controller = VideoPlayerController.network(videoUrl);
      await controller.initialize();
      if (mounted) {
        setState(() {
          _videoControllers[index] = controller;
        });
      }
    } catch (e) {
      print("Erreur lors de l'initialisation de la vidéo: $e");
    }
  }

  void _toggleVideoPlay(int index) {
    if (_videoControllers[index] == null) return;

    setState(() {
      if (_isVideoPlaying[index]) {
        _videoControllers[index]?.pause();
      } else {
        _videoControllers[index]?.play();
        // Pause other videos if playing
        for (int i = 0; i < _isVideoPlaying.length; i++) {
          if (i != index && _isVideoPlaying[i]) {
            _videoControllers[i]?.pause();
            _isVideoPlaying[i] = false;
          }
        }
      }
      _isVideoPlaying[index] = !_isVideoPlaying[index];
    });
  }

  @override
  void dispose() {
    for (var controller in _videoControllers) {
      controller?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final imageUrls = List<String>.from(widget.event['images'] ?? []);
    final videoUrls = List<String>.from(widget.event['videos'] ?? []);
    final dateFormat = DateFormat('EEEE d MMMM y');
    final timeFormat = DateFormat('HH:mm');
    final tags = List<String>.from(widget.event['tags'] ?? []);
    final hasMedia = imageUrls.isNotEmpty || videoUrls.isNotEmpty;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: _buildImageSlider(imageUrls),
              title: Text(
                widget.event['nom'] ?? 'Événement',
                style: const TextStyle(
                  fontSize: 16,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 10,
                      offset: Offset(0, 0),
                    )
                  ],
                ),
              ),
              centerTitle: true,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec catégorie et lieu
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          widget.event['categorieNom'] ?? 'Catégorie',
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(Icons.location_on, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        widget.event['lieuNom'] ?? 'Lieu',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Section Médias (Photos + Vidéos)
                  if (hasMedia) ...[
                    const Text(
                      'Médias',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildMediaSection(imageUrls, videoUrls),
                    const SizedBox(height: 20),
                  ],

                  // Carte avec les dates
                  Card(
                    margin: const EdgeInsets.only(bottom: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildDateItem(
                            icon: Icons.calendar_today,
                            label: 'Début',
                            date: widget.event['dateDebut'].toDate(),
                            format: dateFormat,
                            timeFormat: timeFormat,
                          ),
                          const Divider(),
                          _buildDateItem(
                            icon: Icons.calendar_today,
                            label: 'Fin',
                            date: widget.event['dateFin'].toDate(),
                            format: dateFormat,
                            timeFormat: timeFormat,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ... (le reste de votre code existant reste inchangé)
                  // Prix d'entrée
                  if (widget.event['prixEntree'] != null)
                    Card(
                      margin: const EdgeInsets.only(bottom: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(Icons.attach_money, color: primaryColor),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Prix d\'entrée',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.event['prixEntree'] > 0
                                        ? '${widget.event['prixEntree']} FCFA'
                                        : 'Gratuit',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Localisation
                  Card(
                    margin: const EdgeInsets.only(bottom: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Localisation',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.location_on, color: primaryColor),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.event['lieuNom'] ?? 'Lieu non spécifié',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${widget.event['adresse'] ?? ''}, ${widget.event['ville'] ?? ''}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  // Description
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.event['description'] ?? 'Aucune description disponible',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Équipements
                  if ((widget.event['equipements'] as List?)?.isNotEmpty ?? false)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Services disponibles',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: (widget.event['equipements'] as List)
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

                  // Tags
                  if (tags.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tags',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: tags
                              .map((tag) => Chip(
                                    label: Text(tag),
                                    backgroundColor: Colors.blue.withOpacity(0.1),
                                    labelStyle: const TextStyle(color: Colors.blue),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildActionButtons(primaryColor),
    );
  }

  Widget _buildMediaSection(List<String> imageUrls, List<String> videoUrls) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (imageUrls.isNotEmpty) ...[
          const Text(
            'Photos',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: imageUrls.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: imageUrls[index],
                      width: 120,
                      height: 120,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[200],
                        child: const Center(child: Icon(Icons.error)),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
        
        if (videoUrls.isNotEmpty) ...[
          const Text(
            'Vidéos',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: videoUrls.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: SizedBox(
                    width: 300,
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_videoControllers[index] != null && 
                              _videoControllers[index]!.value.isInitialized)
                            AspectRatio(
                              aspectRatio: _videoControllers[index]!.value.aspectRatio,
                              child: VideoPlayer(_videoControllers[index]!),
                            )
                          else
                            Container(
                              color: Colors.black,
                              child: const Center(child: CircularProgressIndicator())),
                          
                          IconButton(
                            icon: Icon(
                              _isVideoPlaying[index] 
                                  ? Icons.pause 
                                  : Icons.play_arrow,
                              size: 48,
                              color: Colors.white.withOpacity(0.8),
                            ),
                            onPressed: () => _toggleVideoPlay(index),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDateItem({
    required IconData icon,
    required String label,
    required DateTime date,
    required DateFormat format,
    required DateFormat timeFormat,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${format.format(date)} à ${timeFormat.format(date)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImageSlider(List<String> imageUrls) {
    if (imageUrls.isEmpty) {
      return Container(
        color: Colors.grey[200],
        child: Center(
          child: Icon(Icons.event, size: 100, color: Colors.grey[400]),
        ),
      );
    }

    return PageView(
      children: imageUrls.map((url) => CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: Colors.grey[200],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.grey[200],
          child: const Center(child: Icon(Icons.error)),
        ),
      )).toList(),
    );
  }

  Widget _buildActionButtons(Color primaryColor) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.event_available),
                label: const Text('Mettre en partenariat'),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {}
              ),
            ),
          ],
        ),
      ),
    );
  }
}
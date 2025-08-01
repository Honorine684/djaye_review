import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:intl/intl.dart';
import 'package:kkiapay_flutter_sdk/kkiapay_flutter_sdk.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';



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
  double _averageRating = 0.0;
  int _totalReviews = 0;
  bool _isLoadingReviews = true;
   @override
  void initState() {
    super.initState();
    _initializeVideos();
    _loadReviews();
  }
  Future<void> _loadReviews() async {
    try {
      final reviewsSnapshot = await FirebaseFirestore.instance
          .collection('places_reviews')
          .where('placeId', isEqualTo: widget.location['id'])
          .get();

      if (reviewsSnapshot.docs.isEmpty) {
        setState(() {
          _isLoadingReviews = false;
        });
        return;
      }

      double total = 0;
      for (var doc in reviewsSnapshot.docs) {
        total += doc['rating'] ?? 0;
      }

      setState(() {
        _averageRating = total / reviewsSnapshot.docs.length;
        _totalReviews = reviewsSnapshot.docs.length;
        _isLoadingReviews = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des avis: $e');
      setState(() {
        _isLoadingReviews = false;
      });
    }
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
                    _buildRatingSection(),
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
                      const SizedBox(height: 10),
                      _buildAlertPaiement(context,widget.location)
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
    Widget _buildRatingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const Text(
          'Évaluations',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        
        if (_isLoadingReviews)
          const Center(child: CircularProgressIndicator())
        else if (_totalReviews == 0)
          const Text('Aucune évaluation pour le moment')
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    _averageRating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RatingBarIndicator(
                        rating: _averageRating,
                        itemBuilder: (context, index) => const Icon(
                          Icons.star,
                          color: Colors.amber,
                        ),
                        itemCount: 5,
                        itemSize: 20.0,
                        direction: Axis.horizontal,
                      ),
                      Text(
                        '$_totalReviews avis',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => _showAddReviewDialog(),
                child: const Text('Ajouter un avis'),
              ),
            ],
          ),
        const SizedBox(height: 20),
      ],
    );
  }
    Future<void> _showAddReviewDialog() async {
    double newRating = 3.0;
    final commentController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Ajouter un avis'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RatingBar.builder(
                initialRating: 3.0,
                minRating: 1,
                direction: Axis.horizontal,
                allowHalfRating: true,
                itemCount: 5,
                itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                itemBuilder: (context, _) => const Icon(
                  Icons.star,
                  color: Colors.amber,
                ),
                onRatingUpdate: (rating) {
                  newRating = rating;
                },
              ),
              const SizedBox(height: 20),
              TextField(
                controller: commentController,
                decoration: const InputDecoration(
                  labelText: 'Commentaire (optionnel)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () async {
                await _submitReview(newRating, commentController.text);
                Navigator.pop(context);
              },
              child: const Text('Envoyer'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submitReview(double rating, String comment) async {
    try {
    
            User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        print("Aucun utilisateur connecté");
        return;
      }
      
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
          
      String adminNom = userDoc.get('nom') + ' ' + userDoc.get('prenom');

      await FirebaseFirestore.instance.collection('places_reviews').add({
        'placeId': widget.location['id'],
        'userId': currentUser.uid,
        'userName': adminNom,
        'rating': rating,
        'comment': comment.isNotEmpty ? comment : null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _loadReviews();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votre avis a été enregistré')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }
Widget _buildAlertPaiement(BuildContext context, Map<String, dynamic> lieu) {
  if (lieu['periodeGratuiteFinie'] == true && lieu['visibilite'] == true) {
    return AlertDialog(
      title: const Text('Paiement requis'),
      content: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('settings').doc('commissions').get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const CircularProgressIndicator();
          }
          if (snapshot.hasError) {
            return Text('Erreur: ${snapshot.error}');
          }
          final minCommission = snapshot.data?.get('minPlaceCommission') ?? 0;
          return Text(
            'Commission requise: ${NumberFormat("#,###", "fr_FR").format(minCommission)} FCFA\n'
            'Votre lieu sera désactivé dans 7 jours si le paiement n\'est pas effectué',
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Plus tard'),
        ),
        TextButton(
          onPressed: () => _effectuerPaiementCommission(context, lieu['id']),
          child: const Text('Payer maintenant'),
        ),
      ],
    );
  }
  return const SizedBox();
}
Future<void> _effectuerPaiementCommission(BuildContext context, String lieuId) async {
  try {
    final currentUser = Auth().currentUser;
    if (currentUser == null) {
      throw Exception('Utilisateur non connecté');
    }

    final settingsDoc = await FirebaseFirestore.instance
        .collection('settings')
        .doc('commissions')
        .get();
    
    final minCommission = (settingsDoc.get('minPlaceCommission') ?? 0).toDouble();
    if (minCommission <= 0) {
      throw Exception('Commission non configurée');
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();
    
    if (!userDoc.exists) {
      throw Exception("Impossible de récupérer les informations de l'utilisateur");
    }

    final userData = userDoc.data() as Map<String, dynamic>;
    final nom = userData['nom'] ?? '';
    final prenom = userData['prenom'] ?? '';
    final fullName = '$prenom $nom'.trim();
    final phone = userData['phone'] ?? '';

    final kkiapay = KKiaPay(
      amount: minCommission.toInt(),
      countries: ["BJ"],
      phone: phone,
      name: fullName,
      email: currentUser.email ?? "",
      reason: 'Commission pour lieu Djaye',
      data: 'userId:${currentUser.uid},lieuId:$lieuId',
      sandbox: true,
      apikey: dotenv.env['KKIAPAY_PUBLIC_KEY'] ?? '',
      callback: (response, context) => _handleCommissionPayment(
        response, 
        context, 
        lieuId, 
        minCommission,
      ),
      theme: "#6C4BFB",
      paymentMethods: ["momo", "card"],
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => kkiapay),
    );

  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur: ${e.toString()}')),
    );
  }
}

Future<void> _handleCommissionPayment(
  Map<String, dynamic> response, 
  BuildContext context, 
  String lieuId,
  double commissionAmount,
) async {
  if (!mounted) return;

  print("KKiaPay Commission response: $response");

  try {
    final currentUser = Auth().currentUser;
    if (currentUser == null) throw Exception('Utilisateur non connecté');

    final status = response['status'];
    
    if (status == 'SUCCESS' || status == 'success') {
      String transactionId = response['transactionId'] ?? response['transaction_id'] ?? '';
      
      await FirebaseFirestore.instance.collection('users')
        .doc(currentUser.uid)
        .update({
          'solde': FieldValue.increment(-commissionAmount),
        });

      final adminQuery = await FirebaseFirestore.instance.collection('users')
        .where('role', isEqualTo: 'admin')
        .limit(1)
        .get();
      
      if (adminQuery.docs.isNotEmpty) {
        await FirebaseFirestore.instance.collection('users')
          .doc(adminQuery.docs.first.id)
          .update({
            'solde': FieldValue.increment(commissionAmount),
          });
      }

      await FirebaseFirestore.instance.collection('transactions').add({
        'userId': currentUser.uid,
        'lieuId': lieuId,
        'amount': -commissionAmount,
        'type': 'Commission Lieu',
        'date': DateTime.now().toIso8601String(),
        'status': 'Réussi',
        'method': 'KKiaPay',
        'reference': transactionId,
        'description': 'Paiement de commission pour lieu',
      });

      await FirebaseFirestore.instance.collection('lieux')
        .doc(lieuId)
        .update({
          'dernierPaiementCommission': DateTime.now().toIso8601String(),
          'prochainPaiementCommission': DateTime.now().add(Duration(days: 30)).toIso8601String(),
        });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Paiement de commission de ${commissionAmount.toInt()} FCFA réussi!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
      
    } else if (status == 'CANCELLED' || status == 'cancelled') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paiement annulé'),
          backgroundColor: Colors.orange,
        ),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Échec du paiement: ${response['message'] ?? 'Erreur inconnue'}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    print("Erreur lors de l'enregistrement de la transaction de commission: $e");
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Erreur après paiement: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}



}

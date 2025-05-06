import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/components/friend_selector.dart';
import 'package:djaye/components/rating_component.dart';
import 'package:djaye/pages/map/navigation_to.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class PlaceDetailScreen extends StatefulWidget {
  final String placeId;

  const PlaceDetailScreen({
    super.key,
    required this.placeId,
  });

  @override
  _PlaceDetailScreenState createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  final PlaceAnalyticsService _analyticsService = PlaceAnalyticsService();
  final FeedbackService _feedbackService = FeedbackService();

  Place? _place;
  bool _isLoading = true;
  bool _isFavorite = false;
  String? _errorMessage;

  List<Map<String, dynamic>> _reviews = [];
  bool _isLoadingReviews = true;
  bool _hasUserRated = false;
  bool _hasUserVisited = false;

  @override
  void initState() {
    super.initState();
    _loadPlaceDetails();
  }

  Future<void> _loadPlaceDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final docSnapshot = await FirebaseFirestore.instance
          .collection('lieux')
          .doc(widget.placeId)
          .get();

      if (!docSnapshot.exists) {
        setState(() {
          _errorMessage = 'Ce lieu n\'existe pas';
          _isLoading = false;
        });
        return;
      }

      final isPlaceFavorite =
          await _analyticsService.isPlaceFavorite(widget.placeId);

      await _analyticsService.recordView(widget.placeId);

      if (mounted) {
        setState(() {
          _place = Place.fromMap(
            docSnapshot.data() as Map<String, dynamic>,
            widget.placeId,
            isFavorite: isPlaceFavorite,
          );
          _isFavorite = isPlaceFavorite;
          _isLoading = false;
        });

        _loadReviews();
      }
    } catch (e) {
      print('Erreur lors du chargement des détails du lieu: $e');
      if (mounted) {
        setState(() {
          _errorMessage =
              'Erreur lors du chargement des détails. Veuillez réessayer.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadReviews() async {
    if (widget.placeId.isEmpty) return;

    setState(() {
      _isLoadingReviews = true;
    });

    try {
      final reviews = await _feedbackService.getPlaceReviews(widget.placeId);
      final hasRated = await _feedbackService.hasUserRatedPlace(widget.placeId);
      final hasVisited =
          await _feedbackService.hasUserVisitedPlace(widget.placeId);

      setState(() {
        _reviews = reviews;
        _hasUserRated = hasRated;
        _hasUserVisited = hasVisited;
        _isLoadingReviews = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des avis: $e');
      setState(() {
        _isLoadingReviews = false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    if (_place == null) return;

    final result = await _analyticsService.toggleFavorite(widget.placeId);

    if (mounted) {
      setState(() {
        _isFavorite = result;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isFavorite
              ? '${_place!.name} ajouté aux favoris'
              : '${_place!.name} retiré des favoris'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _openMap() {
    if (_place != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => NavigationPage(
            destinationLatitude: _place!.latitude,
            destinationLongitude: _place!.longitude,
            destinationName: _place!.name,
            destinationAddress: _place!.address,
            themeColor: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d\'ouvrir la navigation')),
      );
    }
  }

  // Méthode pour marquer comme visité
  Future<void> _markAsVisited() async {
    if (_place == null) return;

    try {
      final result = await _feedbackService.markPlaceAsVisited(widget.placeId);

      if (result) {
        setState(() {
          _hasUserVisited = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Lieu marqué comme visité'),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      print('Erreur lors du marquage comme visité: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Une erreur est survenue'),
        backgroundColor: Colors.red,
      ));
    }
  }

  //
  Future<void> _ratePlace() async {
    if (_place == null) return;

    showDialog(
      context: context,
      builder: (context) => RatingDialog(
        title: 'Noter ${_place!.name}',
        onSubmitted: (rating, comment) async {
          try {
            final result = await _feedbackService.ratePlace(
              widget.placeId,
              rating,
              comment,
            );

            if (result) {
              _loadReviews();

              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Merci pour votre avis !'),
                backgroundColor: Colors.green,
              ));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Une erreur est survenue'),
                backgroundColor: Colors.red,
              ));
            }
          } catch (e) {
            print('Erreur lors de la notation: $e');
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Une erreur est survenue'),
              backgroundColor: Colors.red,
            ));
          }
        },
      ),
    );
  }

  Future<void> _sharePlace() async {
    if (_place == null) return;

    final result = await showFriendSelectorDialog(
      context,
      itemId: widget.placeId,
      itemType: 'place',
      itemName: _place!.name,
    );

    if (result ?? false) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: Container(
          margin: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        actions: [
          Container(
            margin: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite ? Colors.red : Colors.white,
              ),
              onPressed: _toggleFavorite,
            ),
          ),
          Container(
            margin: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(Icons.share, color: Colors.white),
              onPressed: _sharePlace,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _place != null
                  ? _buildContent()
                  : Center(
                      child: Text('Impossible de charger les informations')),
    );
  }

  Widget _buildContent() {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeaderImage(),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.5),
                        ),
                      ),
                      child: Text(
                        _place!.category,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Spacer(),
                    Row(
                      children: [
                        Icon(
                          Icons.visibility,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        SizedBox(width: 4),
                        Text(
                          '${_place!.views}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  _place!.name,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 18,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _place!.address,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: Icon(Icons.navigation),
                      label: Text('Itinéraire'),
                      onPressed: _openMap,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.1),
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    )
                  ],
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.amber.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.star,
                            color: Colors.amber,
                            size: 16,
                          ),
                          SizedBox(width: 4),
                          Text(
                            _place!.rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _place!.price > 0
                            ? Theme.of(context)
                                .colorScheme
                                .secondary
                                .withOpacity(0.1)
                            : Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _place!.price > 0
                              ? Theme.of(context)
                                  .colorScheme
                                  .secondary
                                  .withOpacity(0.3)
                              : Colors.green.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        _place!.priceFormatted,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _place!.price > 0
                              ? Theme.of(context).colorScheme.secondary
                              : Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
                Divider(height: 32),
                Text(
                  'Description',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  _place!.description,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 24),
                _buildActionButtons(),
                _buildReviewsSection(userId),
                SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderImage() {
    return SizedBox(
      height: 250,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _place!.image.isNotEmpty
              ? Image.network(
                  _place!.image,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    child: Icon(
                      Icons.image_not_supported,
                      size: 50,
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.5),
                    ),
                  ),
                )
              : Container(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: Icon(
                    Icons.place,
                    size: 50,
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.5),
                  ),
                ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.1),
                  Colors.black.withOpacity(0.7),
                ],
                stops: [0.7, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          /* _buildActionButton(
            icon: Icons.call,
            label: 'Appeler',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Fonction d\'appel en développement')),
              );
            },
          ), */
          _buildActionButton(
            icon:
                _hasUserVisited ? Icons.check_circle : Icons.add_circle_outline,
            label: _hasUserVisited ? 'Visité' : 'Visiter',
            onTap: _hasUserVisited ? null : _markAsVisited,
            color: _hasUserVisited ? Colors.green : null,
          ),
          _buildActionButton(
            icon: _hasUserRated ? Icons.star : Icons.star_border,
            label: _hasUserRated ? 'Noté' : 'Noter',
            onTap: _ratePlace,
            color: _hasUserRated ? Colors.amber : null,
          ),
          _buildActionButton(
            icon: Icons.share,
            label: 'Partager',
            onTap: _sharePlace,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final buttonColor = color ?? theme.colorScheme.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: buttonColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: buttonColor,
                size: 24,
              ),
            ),
            SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: buttonColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsSection(String currentUserId) {
    if (_isLoadingReviews) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: ReviewsSection(
        reviews: _reviews,
        onAddReview: _ratePlace,
        hasUserReviewed: _hasUserRated,
        currentUserId: currentUserId,
      ),
    );
  }
}

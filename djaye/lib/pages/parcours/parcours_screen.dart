import 'dart:math';
import 'package:djaye/pages/parcours/etape_card.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class ParcoursScreen extends StatefulWidget {
  final Parcours parcours;
  
  const ParcoursScreen({Key? key, required this.parcours}) : super(key: key);
  
  @override
  _ParcoursScreenState createState() => _ParcoursScreenState();
}

class _ParcoursScreenState extends State<ParcoursScreen> with SingleTickerProviderStateMixin {
  MapboxMap? _mapboxMap;
  int _etapeActuelle = 0;
  bool _mapInitialized = false;
  late AnimationController _animationController;
  final String _mapboxToken = dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? '';
  final MapboxService _mapboxService = MapboxService();
  bool _showDetails = false;
  double _dragExtent = 0.0;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _animationController.forward();
    
    // Configuration de la barre d'état pour qu'elle soit transparente
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          // Carte Mapbox (plein écran)
          _buildMapbox(),
          
          // Overlay du parcours en haut
          _buildHeaderOverlay(),
          
          // Panel des étapes (draggable)
          _buildEtapesPanel(),
        ],
      ),
      floatingActionButton: _buildFloatingButtons(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
  
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.arrow_back, color: Colors.white),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.share, color: Colors.white),
          ),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Partage du parcours en cours de développement')),
            );
          },
        ),
        SizedBox(width: 8),
      ],
    );
  }
  
  Widget _buildMapbox() {
  final isDarkMode = Theme.of(context).brightness == Brightness.dark;

  return SizedBox.expand(
    child: MapWidget(
      key: ValueKey("mapWidget"),
      cameraOptions: CameraOptions(
        center: Point(
          coordinates: Position(
            widget.parcours.etapes[_etapeActuelle].longitude,
            widget.parcours.etapes[_etapeActuelle].latitude,
          )
        ),
        zoom: 14.0,
      ),
      styleUri: isDarkMode ?  MapboxStyles.DARK : MapboxStyles.MAPBOX_STREETS,
      onMapCreated: _onMapCreated,
      onStyleLoadedListener: _onStyleLoaded,
    ),
  );
}
  
  Widget _buildHeaderOverlay() {
  final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Positioned(
      top: MediaQuery.of(context).padding.top + kToolbarHeight,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, -1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _animationController,
          curve: Curves.easeOutBack,
        )),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre et badge du mood
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.parcours.titre,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? DjayeColors.lightText : DjayeColors.primary
                          ),
                        ),
                      ),
                      if (widget.parcours.moodTag != null)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: widget.parcours.moodColor ?? DjayeColors.primary,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            widget.parcours.moodTag!,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 8),
                  
                  // Infos du parcours (budget, étapes, durée)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildInfoChip(
                        icon: Icons.payment,
                        label: "${widget.parcours.budgetTotal.toStringAsFixed(0)} FCFA",
                      ),
                      _buildInfoChip(
                        icon: Icons.place,
                        label: "${widget.parcours.etapes.length} étapes",
                      ),
                      _buildInfoChip(
                        icon: Icons.access_time,
                        label: widget.parcours.dureeEstimee,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildInfoChip({required IconData icon, required String label}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.15),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: Colors.white,
          ),
          SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildEtapesPanel() {
    final screenHeight = MediaQuery.of(context).size.height;
    final minHeight = screenHeight * 0.25;
    final maxHeight = screenHeight * 0.7;
    
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: GestureDetector(
        onVerticalDragUpdate: (details) {
          setState(() {
            _dragExtent -= details.delta.dy;
            _dragExtent = _dragExtent.clamp(0.0, maxHeight - minHeight);
          });
        },
        onVerticalDragEnd: (details) {
          // Animer vers le haut ou le bas selon la vitesse
          final velocity = details.velocity.pixelsPerSecond.dy;
          if (velocity.abs() > 200) {
            if (velocity < 0) {
              // Vers le haut
              _showDetails = true;
              _dragExtent = maxHeight - minHeight;
            } else {
              // Vers le bas
              _showDetails = false;
              _dragExtent = 0;
            }
          } else {
            if (_dragExtent > (maxHeight - minHeight) / 2) {
              _showDetails = true;
              _dragExtent = maxHeight - minHeight;
            } else {
              _showDetails = false;
              _dragExtent = 0;
            }
          }
          setState(() {});
        },
        child: Container(
          height: minHeight + _dragExtent,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                margin: EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              
              // Étape actuelle (aperçu)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Étapes de votre parcours",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _showDetails ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
                        color: Colors.grey[700],
                      ),
                      onPressed: () {
                        setState(() {
                          _showDetails = !_showDetails;
                          _dragExtent = _showDetails ? (maxHeight - minHeight) : 0;
                        });
                      },
                    ),
                  ],
                ),
              ),
              
              // Liste des étapes
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: widget.parcours.etapes.length,
                  itemBuilder: (context, index) {
                    final etape = widget.parcours.etapes[index];
                    final isActive = index == _etapeActuelle;

                    return Dismissible(
                      key: Key(etape.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.centerRight,
                        padding: EdgeInsets.only(right: 20),
                        child: Icon(
                          Icons.delete,
                          color: Colors.red,
                          size: 82,
                        ),
                      ),
                      confirmDismiss: (direction) async {
                        return await showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: Text("Confirmer la suppression"),
                              content: Text(
                                  "Voulez-vous vraiment supprimer cette étape ?"),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                  child: Text("Annuler"),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                  child: Text("Supprimer",
                                      style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            );
                          },
                        );
                      },
                      onDismissed: (direction) async {
                        final deletedIndex = index;
                        final deletedEtape =
                            widget.parcours.etapes[deletedIndex];

                        setState(() {
                          widget.parcours.etapes.removeAt(deletedIndex);
                          if (_etapeActuelle >= deletedIndex) {
                            _etapeActuelle = widget.parcours.etapes.isNotEmpty
                                ? max(0, _etapeActuelle - 1)
                                : -1;
                          }
                        });

                        // Mise à jour de la carte
                        if (_mapInitialized && _mapboxMap != null) {
                          try {
                            // Nouvelle approche
                            final annotations = _mapboxMap!.annotations;

                            // 1. Supprimer tous les marqueurs
                            final pointManager = await annotations
                                .createPointAnnotationManager();
                            await pointManager.deleteAll();

                            // 2. Supprimer tous les tracés
                            final lineManager = await annotations
                                .createPolylineAnnotationManager();
                            await lineManager.deleteAll();

                            // 3. Recréer les éléments
                            await _addMarkers();
                            await _drawRoute();
                          } catch (e) {
                            debugPrint("Erreur mise à jour carte: $e");
                          }
                        }

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Étape supprimée"),
                            duration: Duration(seconds: 2),
                            action: SnackBarAction(
                              label: "Annuler",
                              onPressed: () async {
                                setState(() {
                                  widget.parcours.etapes
                                      .insert(deletedIndex, deletedEtape);
                                  if (_etapeActuelle >= deletedIndex) {
                                    _etapeActuelle++;
                                  }
                                });

                                if (_mapInitialized && _mapboxMap != null) {
                                  final annotations = _mapboxMap!.annotations;
                                  final pointManager = await annotations
                                      .createPointAnnotationManager();
                                  final lineManager = await annotations
                                      .createPolylineAnnotationManager();
                                  await pointManager.deleteAll();
                                  await lineManager.deleteAll();
                                  await _addMarkers();
                                  await _drawRoute();
                                }
                              },
                            ),
                          ),
                        );
                      },
                      child: EtapeCard(
                        etape: etape,
                        index: index,
                        isActive: isActive,
                        showFullDetails: _showDetails,
                        onTap: () {
                          setState(() {
                            _etapeActuelle = index;
                          });
                          _updateActiveMarker();
                          _animateCameraToEtape(etape);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().slideY(
        begin: 1,
        end: 0,
        delay: 200.ms,
        duration: 500.ms,
        curve: Curves.easeOutQuint);
  }
  
  Widget _buildFloatingButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Bouton de navigation
        FloatingActionButton(
          heroTag: "navigation",
          backgroundColor: DjayeColors.primary,
          onPressed: () {
            // Lancement de la navigation vers l'étape actuelle
            final etape = widget.parcours.etapes[_etapeActuelle];
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Navigation vers ${etape.titre}')),
            );
          },
          child: Icon(Icons.navigation, color: Colors.white),
        ),
        SizedBox(height: 12),
        // Réservation
        FloatingActionButton(
          heroTag: "booking",
          backgroundColor: DjayeColors.secondary,
          onPressed: () {
            // Réserver l'étape actuelle
            final etape = widget.parcours.etapes[_etapeActuelle];
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Réservation pour ${etape.titre}')),
            );
          },
          child: Icon(Icons.bookmark_add, color: Colors.white),
        ),
      ],
    ).animate(delay: 500.ms).fade(duration: 300.ms).slideX(
      begin: 1, 
      end: 0, 
      duration: 400.ms,
      curve: Curves.easeOutQuad
    );
  }
  
 void _onMapCreated(MapboxMap mapboxMap) {
  _mapboxMap = mapboxMap;
}

void _onStyleLoaded(StyleLoadedEventData styleLoadedEventData) {
  setState(() {
    _mapInitialized = true;
  });
  
  if (_mapboxMap != null) {
    _addMarkers();
    _drawRoute();
  }
}

void _onStyleLoadedCallback(StyleLoadedEventData styleLoadedEventData) {
  setState(() {
    _mapInitialized = true;
  });
  
  if (_mapboxMap != null) {
    _addMarkers();
    _drawRoute();
  }
}
  
 /*  Future<void> _onStyleLoaded() async {
    setState(() {
      _mapInitialized = true;
    });
    
    if (_mapboxMap != null) {
      await _addMarkers();
      await _drawRoute();
    }
  } */
  
  Future<void> _addMarkers() async {
    if (_mapboxMap == null) return;

    try {
      // Ajout des marqueurs pour chaque étape
      for (int i = 0; i < widget.parcours.etapes.length; i++) {
        final etape = widget.parcours.etapes[i];
        final isActive = i == _etapeActuelle;
        
        await _mapboxService.addMarker(
          mapboxMap: _mapboxMap!,
          id: "marker-etape-$i",
          latitude: etape.latitude,
          longitude: etape.longitude,
          color: isActive 
              ? widget.parcours.moodColor ?? DjayeColors.primary 
              : Colors.grey.shade700,
          text: "${i + 1}",
        );
      }
    } catch (e) {
      print("Erreur lors de l'ajout des marqueurs: $e");
    }
  }
  
  Future<void> _drawRoute() async {
    if (_mapboxMap == null || widget.parcours.etapes.length < 2) return;

    try {
      // Création d'une liste de coordonnées pour la route
      final coordinates = widget.parcours.etapes.map((etape) => 
        [etape.longitude, etape.latitude]
      ).toList();

      // Ajout de la route
      await _mapboxService.addRoute(
        mapboxMap: _mapboxMap!,
        id: "parcours-route",
        coordinates: coordinates,
        color: widget.parcours.moodColor ?? DjayeColors.primary,
      );
      
      // Ajustement de la caméra pour montrer tout l'itinéraire
      await _mapboxService.fitBoundsForEtapes(
        mapboxMap: _mapboxMap!,
        etapes: widget.parcours.etapes,
        padding: 100.0,
      );
    } catch (e) {
      print("Erreur lors du tracé de la route: $e");
    }
  }
  
  void _updateActiveMarker() async {
    // Mise à jour des marqueurs pour refléter l'étape active
    if (_mapboxMap == null) return;
    
    try {
      for (int i = 0; i < widget.parcours.etapes.length; i++) {
        final etape = widget.parcours.etapes[i];
        final isActive = i == _etapeActuelle;
        
        await _mapboxService.addMarker(
          mapboxMap: _mapboxMap!,
          id: "marker-etape-$i",
          latitude: etape.latitude,
          longitude: etape.longitude,
          color: isActive 
              ? widget.parcours.moodColor ?? DjayeColors.primary 
              : Colors.grey.shade700,
          text: "${i + 1}",
        );
      }
    } catch (e) {
      print("Erreur lors de la mise à jour des marqueurs: $e");
    }
  }
  
  void _animateCameraToEtape(ParcoursEtape etape) {
    if (_mapboxMap == null) return;
    
    try {
      _mapboxService.animateCameraTo(
        mapboxMap: _mapboxMap!,
        latitude: etape.latitude,
        longitude: etape.longitude,
        zoom: 15.0,
      );
    } catch (e) {
      print("Erreur lors de l'animation de la caméra: $e");
    }
  }
}
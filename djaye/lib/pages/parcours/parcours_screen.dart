import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/pages/parcours/etape_card.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye/services/home/home_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mp;
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import 'package:djaye/services/parcours/saved_parcours_service.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:geolocator/geolocator.dart' as gl;

class ParcoursScreen extends StatefulWidget {
  final Parcours parcours;

  const ParcoursScreen({super.key, required this.parcours});

  @override
  _ParcoursScreenState createState() => _ParcoursScreenState();
}

class _ParcoursScreenState extends State<ParcoursScreen>
    with SingleTickerProviderStateMixin {
  mp.MapboxMap? _mapboxMap;
  final MapboxService _mapboxService = MapboxService();
  final SavedParcoursService _savedParcoursService = SavedParcoursService();
  late AnimationController _animationController;
  final HomeService _homeService = HomeService();

  int _etapeActuelle = 0;
  bool _mapInitialized = false;
  bool _showDetails = false;
  bool _isNavigating = false;
  double _dragExtent = 0.0;
  bool _isSaving = false;
  late Parcours _parcours;
  
  mp.Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _parcours = widget.parcours;
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _animationController.forward();
    _getCurrentLocation();
    _isNavigating = false;

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    _mapboxMap?.dispose();
    super.dispose();
  }

  Future<void> _saveParcours() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final savedId = await _savedParcoursService.saveParcours(_parcours);
      if (savedId != null) {
        setState(() {
          _parcours = Parcours(
            id: savedId,
            titre: _parcours.titre,
            description: _parcours.description,
            budgetTotal: _parcours.budgetTotal,
            createdAt: _parcours.createdAt,
            etapes: _parcours.etapes,
            moodTag: _parcours.moodTag,
            moodColor: _parcours.moodColor,
          );
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Parcours sauvegardé avec succès')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la sauvegarde du parcours')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _moveEtapeUp(int index) {
    if (index <= 0) return;

    setState(() {
      final etape = _parcours.etapes[index];
      _parcours.etapes[index] = _parcours.etapes[index - 1];
      _parcours.etapes[index - 1] = etape;

      if (_etapeActuelle == index) {
        _etapeActuelle = index - 1;
      } else if (_etapeActuelle == index - 1) {
        _etapeActuelle = index;
      }
    });

    if (_mapInitialized && _mapboxMap != null) {
      _updateMapForReordering();
    }
  }

  void _moveEtapeDown(int index) {
    if (index >= _parcours.etapes.length - 1) return;

    setState(() {
      final etape = _parcours.etapes[index];
      _parcours.etapes[index] = _parcours.etapes[index + 1];
      _parcours.etapes[index + 1] = etape;

      if (_etapeActuelle == index) {
        _etapeActuelle = index + 1;
      } else if (_etapeActuelle == index + 1) {
        _etapeActuelle = index;
      }
    });

    if (_mapInitialized && _mapboxMap != null) {
      _updateMapForReordering();
    }
  }

  void _updateMapForReordering() async {
    try {
      final style = _mapboxMap!.style;

      
      for (int i = 0; i < _parcours.etapes.length; i++) {
        final sourceId = "source-marker-etape-$i";
        final circleLayerId = "circle-layer-marker-etape-$i";
        final textLayerId = "text-layer-marker-etape-$i";

        try {
          if (await style.styleSourceExists(sourceId)) {
            await style.removeStyleSource(sourceId);
          }
          if (await style.styleLayerExists(circleLayerId)) {
            await style.removeStyleLayer(circleLayerId);
          }
          if (await style.styleLayerExists(textLayerId)) {
            await style.removeStyleLayer(textLayerId);
          }
        } catch (e) {
          print("Erreur suppression marqueurs: $e");
        }
      }

      
      final routeSourceId = "route-source-parcours-route";
      final routeOutlineId = "route-outline-parcours-route";
      final routeLineId = "route-line-parcours-route";

      try {
        if (await style.styleSourceExists(routeSourceId)) {
          await style.removeStyleSource(routeSourceId);
        }
        if (await style.styleLayerExists(routeOutlineId)) {
          await style.removeStyleLayer(routeOutlineId);
        }
        if (await style.styleLayerExists(routeLineId)) {
          await style.removeStyleLayer(routeLineId);
        }
      } catch (e) {
        print("Erreur suppression route: $e");
      }

      
      await _addMarkers();
      await _drawRoute();
    } catch (e) {
      print("Erreur mise à jour carte: $e");
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await _homeService.getCurrentLocationR();
      if (position != null) {
        
        setState(() {
          _currentPosition = mp.Position(
            position.longitude,
            position.latitude
          );
        });
        print("Position actuelle $_currentPosition");

        if (_mapInitialized && _mapboxMap != null && _currentPosition != null) {
          
          await _mapboxMap!.location.updateSettings(
            mp.LocationComponentSettings(
              enabled: true,
            ),
          );
          print("Ronaldinho $_currentPosition");
          
          await _mapboxMap!.flyTo(
            mp.CameraOptions(
              center: mp.Point(
                coordinates: _currentPosition!,
              ),
              zoom: 15.0,
            ),
            mp.MapAnimationOptions(duration: 1000),
          );
        }
      } else {
        print("Position actuelle non disponible");
      }
    } catch (e) {
      print("Erreur position: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          _buildMapbox(),
          _buildHeaderOverlay(),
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
            child: _isSaving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(Icons.bookmark_border, color: Colors.white),
          ),
          onPressed: _isSaving ? null : _saveParcours,
        ),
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
              SnackBar(
                  content:
                      Text('Partage du parcours en cours de développement')),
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
      child: mp.MapWidget(
        key: ValueKey("mapWidget"),
        cameraOptions: mp.CameraOptions(
          center: mp.Point(
              coordinates: mp.Position(
            _parcours.etapes[_etapeActuelle].longitude,
            _parcours.etapes[_etapeActuelle].latitude,
          )),
          zoom: 14.0,
        ),
        styleUri: isDarkMode ? mp.MapboxStyles.DARK : mp.MapboxStyles.MAPBOX_STREETS,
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _parcours.titre,
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDarkMode
                                  ? DjayeColors.lightText
                                  : DjayeColors.primary),
                        ),
                      ),
                      if (_parcours.moodTag != null)
                        Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _parcours.moodColor ?? DjayeColors.primary,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            _parcours.moodTag!,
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
                  Row(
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
                          _showDetails
                              ? Icons.keyboard_arrow_down
                              : Icons.keyboard_arrow_up,
                          color: Colors.grey[700],
                        ),
                        onPressed: () {
                          setState(() {
                            _showDetails = !_showDetails;
                            _dragExtent = _showDetails
                                ? (MediaQuery.of(context).size.height * 0.7 -
                                    MediaQuery.of(context).size.height * 0.25)
                                : 0;
                          });
                        },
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
            final velocity = details.velocity.pixelsPerSecond.dy;
            if (velocity.abs() > 200) {
              if (velocity < 0) {
                _showDetails = true;
                _dragExtent = maxHeight - minHeight;
              } else {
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
                          _showDetails
                              ? Icons.keyboard_arrow_down
                              : Icons.keyboard_arrow_up,
                          color: Colors.grey[700],
                        ),
                        onPressed: () {
                          setState(() {
                            _showDetails = !_showDetails;
                            _dragExtent =
                                _showDetails ? (maxHeight - minHeight) : 0;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: _parcours.etapes.length,
                    itemBuilder: (context, index) {
                      final etape = _parcours.etapes[index];
                      final isActive = index == _etapeActuelle;

                      return Dismissible(
                        key: Key(etape.id + index.toString()),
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
                            size: 28,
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
                          final deletedEtape = _parcours.etapes[deletedIndex];

                          setState(() {
                            _parcours.etapes.removeAt(deletedIndex);
                            if (_etapeActuelle >= deletedIndex) {
                              _etapeActuelle = _parcours.etapes.isNotEmpty
                                  ? max(0, _etapeActuelle - 1)
                                  : -1;
                            }
                          });

                          if (_mapInitialized && _mapboxMap != null) {
                            try {
                              _updateMapForReordering();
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
                                    _parcours.etapes
                                        .insert(deletedIndex, deletedEtape);
                                    if (_etapeActuelle >= deletedIndex) {
                                      _etapeActuelle++;
                                    }
                                  });

                                  if (_mapInitialized && _mapboxMap != null) {
                                    _updateMapForReordering();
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
                          onMoveUp:
                              index > 0 ? () => _moveEtapeUp(index) : null,
                          onMoveDown: index < _parcours.etapes.length - 1
                              ? () => _moveEtapeDown(index)
                              : null,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ).animate().slideY(
              begin: 1,
              end: 0,
              delay: 200.ms,
              duration: 500.ms,
              curve: Curves.easeOutQuint,
            ));
  }

  Widget _buildFloatingButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingActionButton(
          heroTag: "navigation",
          backgroundColor: _isNavigating ? Colors.red : Colors.blue,
          onPressed: () async {
            if (_parcours.etapes.isEmpty) return;

            setState(() {
              _isNavigating = !_isNavigating;
            });

            if (_isNavigating) {
              
              await _startNavigation();
            } else {
              
              await _stopNavigation();
            }
          },
          child: Icon(_isNavigating ? Icons.close : Icons.directions,
              color: Colors.white),
        ),
        SizedBox(height: 12),
        if (_isNavigating)
          FloatingActionButton(
            heroTag: "next_etape",
            backgroundColor: Colors.green,
            onPressed: _navigateToNextEtape,
            child: Icon(Icons.arrow_forward, color: Colors.white),
          ),
        if (_isNavigating) SizedBox(height: 12),
        FloatingActionButton(
          heroTag: "booking",
          backgroundColor: DjayeColors.secondary,
          onPressed: () {
            final etape = _parcours.etapes[_etapeActuelle];
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Réservation pour ${etape.titre}')),
            );
          },
          child: Icon(Icons.bookmark_add, color: Colors.white),
        ),
      ],
    )
        .animate(delay: 500.ms)
        .fade(duration: 300.ms)
        .slideX(begin: 1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad);
  }

  void _onMapCreated(mp.MapboxMap mapboxMap) {
    _mapboxMap = mapboxMap;
  }

  void _onStyleLoaded(mp.StyleLoadedEventData data) {
    setState(() {
      _mapInitialized = true;
    });

    
    _mapboxMap?.location.updateSettings(
      mp.LocationComponentSettings(
        enabled: true,
        showAccuracyRing: true,
        pulsingEnabled: true,
        puckBearing: mp.PuckBearing.HEADING,
      ),
    );

    if (_mapboxMap != null) {
      _addMarkers();
      _drawRoute();
    }
  }

  Future<void> _addMarkers() async {
    if (_mapboxMap == null) return;

    try {
      for (int i = 0; i < _parcours.etapes.length; i++) {
        final etape = _parcours.etapes[i];
        final isActive = i == _etapeActuelle;

        await _mapboxService.addMarker(
          mapboxMap: _mapboxMap!,
          id: "marker-etape-$i",
          latitude: etape.latitude,
          longitude: etape.longitude,
          color: isActive
              ? _parcours.moodColor ?? DjayeColors.primary
              : Colors.grey.shade700,
          text: "${i + 1}",
        );
      }
    } catch (e) {
      print("Erreur lors de l'ajout des marqueurs: $e");
    }
  }

  Future<void> _drawRoute() async {
    if (_mapboxMap == null || _parcours.etapes.isEmpty) return;

    try {
      List<mp.Position> allCoordinates = [];

      if (_currentPosition != null) {
        allCoordinates.add(_currentPosition!);
      }

      allCoordinates.addAll(_parcours.etapes
          .map((e) => mp.Position(e.longitude, e.latitude))
          .toList());

      if (allCoordinates.length < 2) return;

      final routeCoordinates = await _mapboxService.getDirections(
        allCoordinates
            .map((p) => [p.lng.toDouble(), p.lat.toDouble()])
            .toList(),
      );

      if (routeCoordinates.isEmpty) return;

      await _mapboxService.addRoute(
        mapboxMap: _mapboxMap!,
        id: "parcours-route",
        coordinates: routeCoordinates,
        color: _parcours.moodColor ?? DjayeColors.primary,
      );

      await _mapboxService.fitBoundsForRoute(
        mapboxMap: _mapboxMap!,
        coordinates: routeCoordinates,
        padding: 100.0,
      );
    } catch (e) {
      print("Erreur tracé route: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de tracer l\'itinéraire: $e')),
      );
    }
  }

  void _updateActiveMarker() async {
    if (_mapboxMap == null) return;

    try {
      for (int i = 0; i < _parcours.etapes.length; i++) {
        final etape = _parcours.etapes[i];
        final isActive = i == _etapeActuelle;

        await _mapboxService.addMarker(
          mapboxMap: _mapboxMap!,
          id: "marker-etape-$i",
          latitude: etape.latitude,
          longitude: etape.longitude,
          color: isActive
              ? _parcours.moodColor ?? DjayeColors.primary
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

  
  Future<void> _startNavigation() async {
    try {
      await _getCurrentLocation();
      setState(() => _etapeActuelle = 0);

      if (_currentPosition == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Impossible d\'obtenir votre position actuelle')),
        );
        setState(() => _isNavigating = false);
        return;
      }

      final currentEtape = _parcours.etapes[_etapeActuelle];

      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Navigation vers: ${currentEtape.titre}'),
          duration: Duration(seconds: 3),
        ),
      );

      
      await _drawRouteToCurrentEtape();

      
      await _enableNavigationMode();

      
      await _mapboxMap?.flyTo(
        mp.CameraOptions(
          center: mp.Point(
            coordinates: mp.Position(
              _currentPosition!.lng,
              _currentPosition!.lat,
            ),
          ),
          zoom: 16.0,
          bearing: 0,
          pitch: 45,
        ),
        mp.MapAnimationOptions(duration: 1000),
      );
    } catch (e) {
      print("Erreur lors du démarrage de la navigation: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du démarrage de la navigation')),
      );
      setState(() => _isNavigating = false);
    }
  }

  
  Future<void> _drawRouteToCurrentEtape() async {
    if (_mapboxMap == null || _currentPosition == null) return;

    try {
      final etape = _parcours.etapes[_etapeActuelle];

      
      final List<List<double>> coordinates = [
        [_currentPosition!.lng as double, _currentPosition!.lat as double],
        [etape.longitude, etape.latitude]
      ];

      
      final routeCoordinates = await _mapboxService.getDirections(coordinates);

      if (routeCoordinates.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de trouver un itinéraire')),
        );
        return;
      }

      
      await _mapboxService.addRoute(
        mapboxMap: _mapboxMap!,
        id: "navigation-route",
        coordinates: routeCoordinates,
        color: _parcours.moodColor ?? DjayeColors.primary,
      );

      
      await _mapboxService.fitBoundsForRoute(
        mapboxMap: _mapboxMap!,
        coordinates: routeCoordinates,
        padding: 100.0,
      );
    } catch (e) {
      print("Erreur lors du tracé de la route: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du tracé de la route: $e')),
      );
    }
  }

  
  Future<void> _enableNavigationMode() async {
    if (_mapboxMap == null) return;

    try {
      
      await _mapboxMap!.location.updateSettings(
        mp.LocationComponentSettings(
          enabled: true,
          pulsingEnabled: true,
          puckBearingEnabled: true,
          puckBearing: mp.PuckBearing.HEADING,
          showAccuracyRing: true,
        ),
      );

      
      
      if (_currentPosition != null) {
        await _mapboxMap!.flyTo(
          mp.CameraOptions(
            center: mp.Point(
              coordinates: _currentPosition!,
            ),
            zoom: 16.0,
            bearing: 0, 
            pitch: 45.0,
          ),
          mp.MapAnimationOptions(duration: 1000),
        );
      }
    } catch (e) {
      print("Erreur lors de l'activation du mode navigation: $e");
    }
  }

  
  void _navigateToNextEtape() async {
    if (!_isNavigating) return;

    if (_etapeActuelle < _parcours.etapes.length - 1) {
      setState(() {
        _etapeActuelle++;
      });

      
      _updateActiveMarker();

      
      await _drawRouteToCurrentEtape();

      final currentEtape = _parcours.etapes[_etapeActuelle];
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Navigation vers: ${currentEtape.titre}'),
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Vous avez atteint la dernière étape du parcours!'),
          duration: Duration(seconds: 3),
        ),
      );

      
      await _stopNavigation();
    }
  }

  
  Future<void> _stopNavigation() async {
    setState(() {
      _isNavigating = false;
    });

    if (_mapboxMap == null) return;

    try {
      
      final routeSourceId = "route-source-navigation-route";
      final routeOutlineId = "route-outline-navigation-route";
      final routeLineId = "route-line-navigation-route";

      final style = _mapboxMap!.style;

      try {
        if (await style.styleSourceExists(routeSourceId)) {
          await style.removeStyleSource(routeSourceId);
        }
        if (await style.styleLayerExists(routeOutlineId)) {
          await style.removeStyleLayer(routeOutlineId);
        }
        if (await style.styleLayerExists(routeLineId)) {
          await style.removeStyleLayer(routeLineId);
        }
      } catch (e) {
        print("Erreur suppression route: $e");
      }

      
      
      await _mapboxMap!.location.updateSettings(
        mp.LocationComponentSettings(
          enabled: true,  
          pulsingEnabled: false,
          puckBearingEnabled: false,
        ),
      );

      
      if (_parcours.etapes.isNotEmpty) {
        await _mapboxService.fitBoundsForEtapes(
          mapboxMap: _mapboxMap!,
          etapes: _parcours.etapes,
          padding: 100.0,
          includeUserLocation: true,
          userPosition: _currentPosition,
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Navigation terminée')),
      );
    } catch (e) {
      print("Erreur lors de l'arrêt de la navigation: $e");
    }
  }
}
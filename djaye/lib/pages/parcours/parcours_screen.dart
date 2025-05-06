import 'dart:async';
import 'dart:math';
import 'package:djaye/pages/parcours/documentation/documentation_etape.dart';
import 'package:djaye/pages/parcours/documentation/historique_parcours.dart';
import 'package:djaye/pages/parcours/edit_etape/edit_etape_page.dart';
import 'package:djaye/pages/parcours/etape_card.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye/services/home/home_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mp;
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import 'package:djaye/services/parcours/saved_parcours_service.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

import 'package:geolocator/geolocator.dart' as gl;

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

  bool _showNavigationUI = true;
  bool _isNearDestination = false;
  double _proximityThreshold = 5000000.0; // Seuil de proximité en mètres 50.0
  Timer? _proximityCheckTimer;
  StreamSubscription? _positionStream;

  String? _parcoursSuiviId;
  List<EtapeSuivie> _etapesSuivies = [];
  final ParcoursSuiviService _parcoursSuiviService = ParcoursSuiviService();
  String? _etapeSuivieActuelleId;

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

    Future.delayed(Duration(seconds: 3), () {
      if (mounted && _parcours.etapes.length > 0) {
        _showSwipeInstructions();
      }
    });

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
  }

  @override
  void dispose() {
    _stopPositionTracking();
    _proximityCheckTimer?.cancel();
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

  Future<void> _updateMapForReordering() async {
    try {
      if (_mapboxMap == null) return;

      final style = _mapboxMap!.style;

      for (int i = 0; i < _parcours.etapes.length + 5; i++) {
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

      final routeSources = [
        "route-source-parcours-route",
        "route-source-navigation-route"
      ];
      final routeLayers = [
        "route-outline-parcours-route",
        "route-line-parcours-route",
        "route-outline-navigation-route",
        "route-line-navigation-route"
      ];

      for (final sourceId in routeSources) {
        try {
          if (await style.styleSourceExists(sourceId)) {
            await style.removeStyleSource(sourceId);
          }
        } catch (e) {
          print("Erreur suppression source route: $e");
        }
      }

      for (final layerId in routeLayers) {
        try {
          if (await style.styleLayerExists(layerId)) {
            await style.removeStyleLayer(layerId);
          }
        } catch (e) {
          print("Erreur suppression couche route: $e");
        }
      }

      await _addMarkers();
      await _drawRoute();

      await _mapboxService.fitBoundsForEtapes(
        mapboxMap: _mapboxMap!,
        etapes: _parcours.etapes,
        padding: 100.0,
        includeUserLocation: true,
        userPosition: _currentPosition,
      );

      print("Carte mise à jour avec succès");
    } catch (e) {
      print("Erreur lors de la mise à jour complète de la carte: $e");
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await _homeService.getCurrentLocationR();
      if (position != null) {
        setState(() {
          _currentPosition = mp.Position(position.longitude, position.latitude);
        });
        print("Position actuelle $_currentPosition");

        if (_mapInitialized && _mapboxMap != null && _currentPosition != null) {
          await _mapboxMap!.location.updateSettings(
            mp.LocationComponentSettings(
              enabled: true,
            ),
          );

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
      appBar: _isNavigating && !_showNavigationUI ? null : _buildAppBar(),
      body: Stack(
        children: [
          _buildMapbox(),
          if (!_isNavigating || (_isNavigating && _showNavigationUI))
            _buildHeaderOverlay(),
          if (!_isNavigating || (_isNavigating && _showNavigationUI))
            _buildEtapesPanel(),
          if (_isNavigating) _buildNavigationControls(),
          if (_isNavigating && _isNearDestination) _buildArrivalPrompt(),
        ],
      ),
      floatingActionButton: _isNavigating && !_showNavigationUI
          ? _buildNavigationFAB()
          : _buildFloatingButtons(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildNavigationFAB() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingActionButton(
          heroTag: "toggle_ui",
          backgroundColor: Colors.white,
          onPressed: _toggleNavigationUI,
          child: Icon(Icons.menu, color: DjayeColors.primary),
        ).animate().fade(duration: 300.ms),
        SizedBox(height: 12),
        FloatingActionButton(
          heroTag: "recenter",
          backgroundColor: Colors.blue.shade700,
          onPressed: _recenterCamera,
          child: Icon(Icons.my_location, color: Colors.white),
        )
            .animate()
            .fade(duration: 300.ms)
            .slideY(begin: 0.5, end: 0, duration: 400.ms),
        SizedBox(height: 12),
        FloatingActionButton(
          heroTag: "stop_navigation",
          backgroundColor: Colors.red,
          onPressed: _stopNavigation,
          child: Icon(Icons.close, color: Colors.white),
        )
            .animate()
            .fade(duration: 300.ms)
            .slideY(begin: 1, end: 0, duration: 500.ms),
        if (_etapeActuelle < _parcours.etapes.length - 1) SizedBox(height: 12),
        if (_etapeActuelle < _parcours.etapes.length - 1)
          FloatingActionButton(
            heroTag: "next_etape",
            backgroundColor: Colors.green,
            onPressed: _navigateToNextEtape,
            child: Icon(Icons.arrow_forward, color: Colors.white),
          )
              .animate()
              .fade(duration: 300.ms)
              .slideY(begin: 1.5, end: 0, duration: 600.ms),
      ],
    );
  }

  Widget _buildNavigationControls() {
    final etape = _parcours.etapes[_etapeActuelle];
    final screenWidth = MediaQuery.of(context).size.width;

    return AnimatedPositioned(
      duration: Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      top: _showNavigationUI ? -100 : MediaQuery.of(context).padding.top + 10,
      left: 0,
      right: 0,
      child: Container(
        width: screenWidth,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _parcours.moodColor ?? DjayeColors.primary,
                    radius: 18,
                    child: Text(
                      "${_etapeActuelle + 1}",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          etape.titre,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4),
                        Text(
                          etape.adresse,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.5, end: 0),
    );
  }

  void _toggleNavigationUI() {
    setState(() {
      _showNavigationUI = !_showNavigationUI;
    });
  }

  void _recenterCamera() async {
    if (_mapboxMap == null || _currentPosition == null) return;

    try {
      final position = await gl.Geolocator.getCurrentPosition(
          desiredAccuracy: gl.LocationAccuracy.high);

      _updateUserPosition(position);

      double bearing = 0;
      if (position.heading != null && position.heading! > 0) {
        bearing = position.heading!;
      }

      await _mapboxMap!.flyTo(
        mp.CameraOptions(
          center: mp.Point(
            coordinates: mp.Position(position.longitude, position.latitude),
          ),
          zoom: 17.0,
          bearing: bearing,
          pitch: 45.0,
        ),
        mp.MapAnimationOptions(duration: 500),
      );
    } catch (e) {
      print("Erreur lors du recentrage de la caméra: $e");
    }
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
        styleUri:
            isDarkMode ? mp.MapboxStyles.DARK : mp.MapboxStyles.MAPBOX_STREETS,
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
                            borderRadius: BorderRadius.circular(16),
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
                          onEdit: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EditEtapePage(
                                  moodTag: _parcours.moodTag ?? 'joyeux',
                                  etape: etape,
                                  onUpdate: (updatedEtape) {
                                    setState(() {
                                      List<ParcoursEtape> updatedEtapes =
                                          List<ParcoursEtape>.from(
                                              _parcours.etapes);
                                      updatedEtapes[index] = updatedEtape;

                                      _parcours = Parcours(
                                        id: _parcours.id,
                                        titre: _parcours.titre,
                                        description: _parcours.description,
                                        budgetTotal: _parcours.budgetTotal,
                                        createdAt: _parcours.createdAt,
                                        etapes: updatedEtapes,
                                        moodTag: _parcours.moodTag,
                                        moodColor: _parcours.moodColor,
                                      );

                                      if (_etapeActuelle == index) {
                                        _animateCameraToEtape(updatedEtape);
                                        _updateActiveMarker();
                                      }
                                    });

                                    if (_mapInitialized && _mapboxMap != null) {
                                      _updateMapForReordering();
                                    }

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Étape mise à jour avec succès'),
                                        duration: Duration(seconds: 2),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ).then((_) {
                              setState(() {});
                            });
                          },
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

  void _showSwipeInstructions() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.swipe_left, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Glissez vers la gauche pour supprimer une étape',
                style: TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
        SizedBox(height: 12),
        FloatingActionButton(
          heroTag: "history",
          backgroundColor: Colors.purple,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => HistoriqueParcoursPage(),
              ),
            );
          },
          child: Icon(Icons.history, color: Colors.white),
          tooltip: 'Historique des parcours',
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

      print("Marqueurs actifs mis à jour");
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
      setState(() {
        _etapeActuelle = 0;
        _showNavigationUI = false;
        _isNearDestination = false;
      });

      if (_currentPosition == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Impossible d\'obtenir votre position actuelle')),
        );
        setState(() => _isNavigating = false);
        return;
      }

      //
      final parcoursSuivi =
          await _parcoursSuiviService.demarrerParcours(_parcours);
      if (parcoursSuivi != null) {
        setState(() {
          _parcoursSuiviId = parcoursSuivi.id;
        });

        final etapesSuivies =
            await _parcoursSuiviService.getEtapesSuivies(_parcoursSuiviId!);
        setState(() {
          _etapesSuivies = etapesSuivies;
          if (etapesSuivies.isNotEmpty) {
            _etapeSuivieActuelleId = etapesSuivies[_etapeActuelle].id;
          }
        });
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

      _startProximityCheck();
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
    if (_mapboxMap == null || _currentPosition == null) return;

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

      await _mapboxMap!.flyTo(
        mp.CameraOptions(
          center: mp.Point(
            coordinates: _currentPosition!,
          ),
          zoom: 17.0,
          bearing: 0,
          pitch: 45.0,
        ),
        mp.MapAnimationOptions(duration: 1000),
      );

      _stopPositionTracking();
      _startPositionTracking();
    } catch (e) {
      print("Erreur lors de l'activation du mode navigation: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Erreur lors de l\'activation du mode navigation')),
      );
    }
  }

  void _startPositionTracking() {
    try {
      gl.LocationSettings locationSettings = gl.LocationSettings(
        accuracy: gl.LocationAccuracy.high,
        distanceFilter: 5,
      );

      _positionStream =
          gl.Geolocator.getPositionStream(locationSettings: locationSettings)
              .listen((gl.Position? position) {
        if (position != null && _mapboxMap != null && _isNavigating) {
          _updateUserPosition(position);

          if (_isNavigating && !_showNavigationUI) {
            _updateCameraPosition(position);
          }
        }
      });
    } catch (e) {
      print("Erreur lors du démarrage du suivi de position: $e");
    }
  }

  void _stopPositionTracking() {
    _positionStream?.cancel();
    _positionStream = null;
  }

  void _updateUserPosition(gl.Position position) {
    setState(() {
      _currentPosition = mp.Position(position.longitude, position.latitude);
    });
  }

  void _updateCameraPosition(gl.Position position) {
    if (_mapboxMap == null) return;

    double bearing = 0;
    if (position.heading != null && position.heading! > 0) {
      bearing = position.heading!;
    }

    _mapboxMap!.setCamera(
      mp.CameraOptions(
        center: mp.Point(
          coordinates: mp.Position(position.longitude, position.latitude),
        ),
        zoom: 17.0,
        bearing: bearing,
        pitch: 45.0,
      ),
    );
  }

  void _navigateToNextEtape() async {
    if (!_isNavigating) return;

    if (_etapeActuelle < _parcours.etapes.length - 1) {
      setState(() {
        _etapeActuelle++;
      });

      if (_etapesSuivies.length > _etapeActuelle) {
        setState(() {
          _etapeSuivieActuelleId = _etapesSuivies[_etapeActuelle].id;
        });
      } else {
        if (_parcoursSuiviId != null) {
          final etapesSuivies =
              await _parcoursSuiviService.getEtapesSuivies(_parcoursSuiviId!);
          setState(() {
            _etapesSuivies = etapesSuivies;
            if (etapesSuivies.length > _etapeActuelle) {
              _etapeSuivieActuelleId = etapesSuivies[_etapeActuelle].id;
            }
          });
        }
      }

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
      if (_parcoursSuiviId != null) {
        _afficherDialogueFinParcours();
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
  }

  Future<void> _stopNavigation() async {
    setState(() {
      _isNavigating = false;
      _showNavigationUI = true;
      _isNearDestination = false;
    });

    _stopProximityCheck();
    _stopPositionTracking();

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

      if (_parcoursSuiviId != null) {
        final parcoursSuivi =
            await _parcoursSuiviService.getParcoursSuivi(_parcoursSuiviId!);
        if (parcoursSuivi != null &&
            parcoursSuivi.status == ParcoursSuiviStatus.termine) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Parcours terminé! Consultez vos souvenirs dans "Mes Parcours"'),
              duration: Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Voir',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => HistoriqueParcoursPage(),
                    ),
                  );
                },
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Navigation terminée')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Navigation terminée')),
        );
      }
    } catch (e) {
      print("Erreur lors de l'arrêt de la navigation: $e");
    }
  }

  void _startProximityCheck() {
    _stopProximityCheck();

    _proximityCheckTimer = Timer.periodic(Duration(seconds: 5), (timer) {
      _checkProximityToCurrentEtape();
    });

    _checkProximityToCurrentEtape();
  }

  void _stopProximityCheck() {
    _proximityCheckTimer?.cancel();
    _proximityCheckTimer = null;
  }

  void _checkProximityToCurrentEtape() async {
    if (!_isNavigating || _currentPosition == null || _parcours.etapes.isEmpty)
      return;

    try {
      final currentEtape = _parcours.etapes[_etapeActuelle];

      final distance = _calculateDistance(
          _currentPosition!.lat as double,
          _currentPosition!.lng as double,
          currentEtape.latitude,
          currentEtape.longitude);

      if (distance <= _proximityThreshold && !_isNearDestination) {
        setState(() {
          _isNearDestination = true;
        });

        if (_parcoursSuiviId != null && _etapeSuivieActuelleId != null) {
          await _parcoursSuiviService.marquerArriveeEtape(
            _parcoursSuiviId!,
            _parcours.etapes[_etapeActuelle].id,
          );
        }

        HapticFeedback.mediumImpact();
      } else if (distance > _proximityThreshold && _isNearDestination) {
        setState(() {
          _isNearDestination = false;
        });
      }
    } catch (e) {
      print("Erreur lors de la vérification de proximité: $e");
    }
  }

  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371000;
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);

    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final double distance = earthRadius * c;

    return distance;
  }

  double _toRadians(double degree) {
    return degree * pi / 180;
  }

  Widget _buildArrivalPrompt() {
    final etape = _parcours.etapes[_etapeActuelle];

    return Positioned(
      bottom: 80,
      left: 16,
      right: 16,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Vous êtes arrivé!",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: DjayeColors.primary,
              ),
            ),
            SizedBox(height: 8),
            Text(
              "Vous êtes à proximité de: ${etape.titre}",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[800],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _documentCurrentEtape,
                  icon: Icon(Icons.camera_alt),
                  label: Text("Documenter"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DjayeColors.primary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _continueNavigation,
                  icon: Icon(Icons.arrow_forward),
                  label: Text("Continuer"),
                  style: TextButton.styleFrom(
                    foregroundColor: DjayeColors.secondary,
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ).animate().fadeIn(duration: 500.ms).slide(
            begin: Offset(0, 1),
            end: Offset.zero,
            duration: 500.ms,
            curve: Curves.easeOutQuint,
          ),
    );
  }

  void _documentCurrentEtape() async {
    final etape = _parcours.etapes[_etapeActuelle];

    setState(() {
      _isNearDestination = false;
    });

    if (_parcoursSuiviId == null || _etapeSuivieActuelleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: données de suivi non disponibles')),
      );
      return;
    }

    // Récupérer l'étape suivie actuelle
    final etapesSuivies =
        await _parcoursSuiviService.getEtapesSuivies(_parcoursSuiviId!);
    final etapeSuivieActuelle = etapesSuivies.firstWhere(
      (e) => e.id == _etapeSuivieActuelleId,
      orElse: () => etapesSuivies[_etapeActuelle],
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DocumentationEtapePage(
          etape: etape,
          parcoursSuiviId: _parcoursSuiviId!,
          etapeSuivieId: etapeSuivieActuelle.id,
          mediasExistants: etapeSuivieActuelle.medias,
          onMediasUpdated: (medias) {
            // Cette fonction est appelée quand les médias sont mis à jour
            setState(() {
              // Mettre à jour les médias en local
              if (_etapesSuivies.isNotEmpty &&
                  _etapeActuelle < _etapesSuivies.length) {
                // Déterminer le type d'icône
                String iconType = 'place';
                if (etape.icon == Icons.restaurant)
                  iconType = 'restaurant';
                else if (etape.icon == Icons.beach_access)
                  iconType = 'beach_access';
                else if (etape.icon == Icons.icecream)
                  iconType = 'icecream';
                else if (etape.icon == Icons.museum)
                  iconType = 'museum';
                else if (etape.icon == Icons.fastfood)
                  iconType = 'fastfood';
                else if (etape.icon == Icons.music_note)
                  iconType = 'music_note';
                else if (etape.icon == Icons.coffee)
                  iconType = 'coffee';
                else if (etape.icon == Icons.shopping_bag)
                  iconType = 'shopping_bag';
                else if (etape.icon == Icons.local_bar)
                  iconType = 'local_bar';
                else if (etape.icon == Icons.fitness_center)
                  iconType = 'fitness_center';
                else if (etape.icon == Icons.park)
                  iconType = 'park';
                else if (etape.icon == Icons.movie) iconType = 'movie';

                _etapesSuivies[_etapeActuelle] = EtapeSuivie(
                  id: _etapesSuivies[_etapeActuelle].id,
                  parcoursId: _etapesSuivies[_etapeActuelle].parcoursId,
                  parcoursEtapeId:
                      _etapesSuivies[_etapeActuelle].parcoursEtapeId,
                  parcoursSuiviId:
                      _etapesSuivies[_etapeActuelle].parcoursSuiviId,
                  userId: _etapesSuivies[_etapeActuelle].userId,
                  dateArrivee: _etapesSuivies[_etapeActuelle].dateArrivee,
                  dateCompletion: _etapesSuivies[_etapeActuelle].dateCompletion,
                  rating: _etapesSuivies[_etapeActuelle].rating,
                  commentaire: _etapesSuivies[_etapeActuelle].commentaire,
                  status: _etapesSuivies[_etapeActuelle].status,
                  medias: medias,
                  ordre: _etapesSuivies[_etapeActuelle].ordre,
                  // Inclure les informations de l'étape originale
                  titre: etape.titre,
                  description: etape.description,
                  lieu: etape.lieu,
                  adresse: etape.adresse,
                  latitude: etape.latitude,
                  longitude: etape.longitude,
                  prix: etape.prix,
                  heure: etape.heure,
                  imageUrl: etape.imageUrl,
                  tags: etape.tags,
                  iconType: iconType,
                );
              }
            });
          },
          onTerminer: () {
            // Cette fonction est appelée quand l'étape est terminée
            _navigateToNextEtape();
          },
        ),
      ),
    );
  }

  void _continueNavigation() {
    setState(() {
      _isNearDestination = false;
    });

    if (_etapeActuelle < _parcours.etapes.length - 1) {
      _navigateToNextEtape();
    } else {
      if (_parcoursSuiviId != null) {
        _afficherDialogueFinParcours();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Vous avez terminé toutes les étapes du parcours!'),
            duration: Duration(seconds: 3),
          ),
        );
        _stopNavigation();
      }
    }
  }

  void _afficherDialogueFinParcours() {
    double rating = 3.0;
    final commentaireController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Félicitations!'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.celebration,
                  color: DjayeColors.primary,
                  size: 48,
                ),
                SizedBox(height: 16),
                Text(
                  'Vous avez terminé toutes les étapes du parcours "${_parcours.titre}"!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 24),
                Text('Comment avez-vous trouvé ce parcours?'),
                SizedBox(height: 16),
                StatefulBuilder(
                  builder: (context, setState) => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = index + 1.0;
                      return IconButton(
                        icon: Icon(
                          starValue <= rating ? Icons.star : Icons.star_border,
                          color: DjayeColors.primary,
                          size: 32,
                        ),
                        onPressed: () {
                          setState(() {
                            rating = starValue;
                          });
                        },
                      );
                    }),
                  ),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: commentaireController,
                  decoration: InputDecoration(
                    labelText: 'Commentaire (optionnel)',
                    border: OutlineInputBorder(),
                    hintText: 'Partagez votre expérience...',
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _stopNavigation();
              },
              child: Text('Plus tard'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();

                if (_parcoursSuiviId != null) {
                  bool success = await _parcoursSuiviService.terminerParcours(
                    _parcoursSuiviId!,
                    rating,
                    commentaireController.text,
                  );

                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Parcours terminé et évalué avec succès!'),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                }

                _stopNavigation();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: DjayeColors.primary,
                foregroundColor: Colors.white,
              ),
              child: Text('Terminer'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDocumentationSheet(ParcoursEtape etape) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.all(20),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              SizedBox(height: 20),
              Text(
                "Documenter votre visite",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10),
              Text(
                etape.titre,
                style: TextStyle(
                  fontSize: 16,
                  color: DjayeColors.primary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildDocumentationOption(
                    context,
                    icon: Icons.camera_alt,
                    title: "Photo",
                    onTap: () => _takePhoto(context, etape),
                  ),
                  _buildDocumentationOption(
                    context,
                    icon: Icons.videocam,
                    title: "Vidéo",
                    onTap: () => _recordVideo(context, etape),
                  ),
                  _buildDocumentationOption(
                    context,
                    icon: Icons.note_add,
                    title: "Note",
                    onTap: () => _addNote(context, etape),
                  ),
                ],
              ),
              SizedBox(height: 30),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[200],
                  foregroundColor: Colors.black87,
                  padding: EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text("Annuler"),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDocumentationOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 80,
        height: 100,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 36,
              color: DjayeColors.primary,
            ),
            SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _takePhoto(BuildContext context, ParcoursEtape etape) async {
    Navigator.pop(context);

    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(source: ImageSource.camera);

      if (photo != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo sauvegardée pour: ${etape.titre}')),
        );
      }
    } catch (e) {
      print("Erreur lors de la prise de photo: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la prise de photo')),
      );
    }

    _continueNavigation();
  }

  void _recordVideo(BuildContext context, ParcoursEtape etape) async {
    Navigator.pop(context);

    try {
      final picker = ImagePicker();
      final XFile? video = await picker.pickVideo(source: ImageSource.camera);

      if (video != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vidéo sauvegardée pour: ${etape.titre}')),
        );
      }
    } catch (e) {
      print("Erreur lors de l'enregistrement vidéo: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'enregistrement vidéo')),
      );
    }

    _continueNavigation();
  }

  void _addNote(BuildContext context, ParcoursEtape etape) {
    Navigator.pop(context);

    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Ajouter une note"),
        content: TextField(
          controller: noteController,
          decoration: InputDecoration(
            hintText: "Votre expérience à ${etape.titre}...",
            border: OutlineInputBorder(),
          ),
          maxLines: 5,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);

              if (noteController.text.isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text('Note sauvegardée pour: ${etape.titre}')),
                );
              }

              _continueNavigation();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: DjayeColors.primary,
            ),
            child: Text("Sauvegarder"),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mp;
import 'package:geolocator/geolocator.dart' as gl;
import 'dart:ui';
import 'package:djaye/services/home/home_service.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class NavigationPage extends StatefulWidget {
  final double destinationLatitude;
  final double destinationLongitude;
  final String destinationName;
  final String destinationAddress;
  final Color? themeColor;

  const NavigationPage({
    Key? key,
    required this.destinationLatitude,
    required this.destinationLongitude,
    required this.destinationName,
    this.destinationAddress = '',
    this.themeColor,
  }) : super(key: key);

  @override
  _NavigationPageState createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> with SingleTickerProviderStateMixin {
  mp.MapboxMap? _mapboxMap;
  final MapboxService _mapboxService = MapboxService();
  final HomeService _homeService = HomeService();
  late AnimationController _animationController;

  bool _mapInitialized = false;
  bool _isNavigating = false;
  bool _showNavigationUI = true;
  bool _isNearDestination = false;
  
  mp.Position? _userPosition;
  mp.Point? _destinationPoint;
  
  double _proximityThreshold = 50.0; // Seuil de proximité en mètres
  Timer? _proximityCheckTimer;
  StreamSubscription? _positionStream;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _animationController.forward();
    
    _destinationPoint = mp.Point(
      coordinates: mp.Position(
        widget.destinationLongitude, 
        widget.destinationLatitude
      ),
    );
    
    _getCurrentLocation();
    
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

  Future<void> _getCurrentLocation() async {
    try {
      final position = await _homeService.getCurrentLocationR();
      if (position != null) {
        setState(() {
          _userPosition = mp.Position(position.longitude, position.latitude);
        });

        if (_mapInitialized && _mapboxMap != null && _userPosition != null) {
          await _mapboxMap!.location.updateSettings(
            mp.LocationComponentSettings(
              enabled: true,
            ),
          );

          await _mapboxMap!.flyTo(
            mp.CameraOptions(
              center: mp.Point(
                coordinates: _userPosition!,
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
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenWidth < 380 || screenHeight < 700;
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _isNavigating && !_showNavigationUI ? null : _buildAppBar(),
      body: Stack(
        children: [
          _buildMapbox(),
          
          if (!_isNavigating || (_isNavigating && _showNavigationUI))
            _buildInstructionsOverlay(screenWidth),
            
          if (_isNavigating) 
            _buildNavigationHeader(screenWidth),

          if (_isNavigating && _isNearDestination) 
            _buildArrivalPrompt(screenWidth),
        ],
      ),
      floatingActionButton: _isNavigating && !_showNavigationUI
          ? _buildNavigationFAB(isSmallScreen)
          : _buildStartNavigationButton(),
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
      title: Text(
        'Navigation',
        style: TextStyle(
          color: Colors.white,
          shadows: [
            Shadow(
              offset: Offset(0, 1),
              blurRadius: 3.0,
              color: Colors.black.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapbox() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return SizedBox.expand(
      child: mp.MapWidget(
        key: ValueKey("mapWidget"),
        cameraOptions: mp.CameraOptions(
          center: _destinationPoint,
          zoom: 14.0,
        ),
        styleUri: isDarkMode ? mp.MapboxStyles.DARK : mp.MapboxStyles.MAPBOX_STREETS,
        onMapCreated: _onMapCreated,
        onStyleLoadedListener: _onStyleLoaded,
      ),
    );
  }

  Widget _buildInstructionsOverlay(double screenWidth) {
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
              width: screenWidth - 32,
              padding: EdgeInsets.all(16),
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
                  Text(
                    widget.destinationName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode
                                  ? DjayeColors.lightText
                                  : DjayeColors.primary,
                     /*  shadows: [
                        Shadow(
                          offset: Offset(0, 1),
                          blurRadius: 3.0,
                          color: Colors.black.withOpacity(0.5),
                        ),
                      ], */
                    ),
                  ),
                  if (widget.destinationAddress.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: Colors.white.withOpacity(0.8),
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              widget.destinationAddress,
                              style: TextStyle(
                                fontSize: 14,
                                color: isDarkMode? Colors.white.withOpacity(0.8) : Colors.black,
                                /* shadows: [
                                  Shadow(
                                    offset: Offset(0, 1),
                                    blurRadius: 2.0,
                                    color: Colors.black.withOpacity(0.5),
                                  ),
                                ], */
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(height: 12),
                  Center(
                    child: Text(
                      _isNavigating
                          ? "Navigation en cours..."
                          : "Appuyez sur le bouton pour démarrer la navigation",
                      style: TextStyle(
                        fontSize: 14,
                        color: isDarkMode? Colors.white.withOpacity(0.8) : Colors.black,
                       /*  shadows: [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 2.0,
                            color: Colors.black.withOpacity(0.5),
                          ),
                        ], */
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationHeader(double screenWidth) {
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
                    backgroundColor: widget.themeColor ?? DjayeColors.primary,
                    radius: 18,
                    child: Icon(
                      Icons.navigation,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.destinationName,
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
                          widget.destinationAddress,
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

  Widget _buildStartNavigationButton() {
    final themeColor = widget.themeColor ?? DjayeColors.primary;
    
    return FloatingActionButton.extended(
      onPressed: _startNavigation,
      backgroundColor: themeColor,
      icon: Icon(Icons.navigation, color: Colors.white),
      label: Text(
        "Démarrer l'itinéraire",
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    )
    .animate(delay: 300.ms)
    .fade(duration: 300.ms)
    .slideY(begin: 0.5, end: 0, duration: 400.ms, curve: Curves.easeOutQuad);
  }

  Widget _buildNavigationFAB(bool isSmallScreen) {
    final spacing = isSmallScreen ? 8.0 : 12.0;
    final iconSize = isSmallScreen ? 20.0 : 24.0;
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingActionButton(
          heroTag: "toggle_ui",
          backgroundColor: Colors.white,
          onPressed: _toggleNavigationUI,
          child: Icon(Icons.menu, color: DjayeColors.primary, size: iconSize),
        ).animate().fade(duration: 300.ms),
        SizedBox(height: spacing),
        FloatingActionButton(
          heroTag: "recenter",
          backgroundColor: Colors.blue.shade700,
          onPressed: _recenterCamera,
          child: Icon(Icons.my_location, color: Colors.white, size: iconSize),
        )
        .animate()
        .fade(duration: 300.ms)
        .slideY(begin: 0.5, end: 0, duration: 400.ms),
        SizedBox(height: spacing),
        FloatingActionButton(
          heroTag: "stop_navigation",
          backgroundColor: Colors.red,
          onPressed: _stopNavigation,
          child: Icon(Icons.close, color: Colors.white, size: iconSize),
        )
        .animate()
        .fade(duration: 300.ms)
        .slideY(begin: 1, end: 0, duration: 500.ms),
      ],
    );
  }

  Widget _buildArrivalPrompt(double screenWidth) {
    return Positioned(
      bottom: 80,
      left: 16,
      right: 16,
      child: Container(
        width: screenWidth - 32,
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
            Icon(
              Icons.check_circle,
              color: widget.themeColor ?? DjayeColors.primary,
              size: 40,
            ),
            SizedBox(height: 12),
            Text(
              "Vous êtes arrivé!",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: widget.themeColor ?? DjayeColors.primary,
              ),
            ),
            SizedBox(height: 8),
            Text(
              "Vous êtes à proximité de: ${widget.destinationName}",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[800],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _stopNavigation,
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.themeColor ?? DjayeColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text("Terminer la navigation"),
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
      _addDestinationMarker();
      if (_userPosition != null) {
        _drawRoute();
      }
    }
  }

  Future<void> _addDestinationMarker() async {
    if (_mapboxMap == null || _destinationPoint == null) return;

    try {
      await _mapboxService.addMarker(
        mapboxMap: _mapboxMap!,
        id: "destination",
        latitude: widget.destinationLatitude,
        longitude: widget.destinationLongitude,
        color: widget.themeColor ?? DjayeColors.primary,
      );
    } catch (e) {
      print("Erreur lors de l'ajout du marqueur de destination: $e");
    }
  }

  Future<void> _drawRoute() async {
    if (_mapboxMap == null || _userPosition == null || _destinationPoint == null) return;

    try {
      final List<List<double>> coordinates = [
        [_userPosition!.lng as double, _userPosition!.lat as double],
        [widget.destinationLongitude, widget.destinationLatitude]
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
        color: widget.themeColor ?? DjayeColors.primary,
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

  Future<void> _startNavigation() async {
    try {
      await _getCurrentLocation();
      
      if (_userPosition == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible d\'obtenir votre position actuelle')),
        );
        return;
      }

      setState(() {
        _isNavigating = true;
        _showNavigationUI = false;
        _isNearDestination = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Navigation vers: ${widget.destinationName}'),
          duration: Duration(seconds: 3),
        ),
      );

      await _drawRoute();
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

  Future<void> _enableNavigationMode() async {
    if (_mapboxMap == null || _userPosition == null) return;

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
            coordinates: _userPosition!,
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
        SnackBar(content: Text('Erreur lors de l\'activation du mode navigation')),
      );
    }
  }

  void _toggleNavigationUI() {
    setState(() {
      _showNavigationUI = !_showNavigationUI;
    });
  }

  void _recenterCamera() async {
    if (_mapboxMap == null || _userPosition == null) return;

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

      // Ajuster la caméra pour montrer à la fois l'utilisateur et la destination
      if (_userPosition != null && _destinationPoint != null) {
        final List<mp.Position> positions = [
          _userPosition!,
          _destinationPoint!.coordinates,
        ];

        final coordinates = positions
          .map((pos) => [pos.lng as double, pos.lat as double])
          .toList();

        await _mapboxService.fitBoundsForRoute(
          mapboxMap: _mapboxMap!,
          coordinates: coordinates,
          padding: 100.0,
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Navigation terminée')),
      );
    } catch (e) {
      print("Erreur lors de l'arrêt de la navigation: $e");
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
      _userPosition = mp.Position(position.longitude, position.latitude);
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

  void _startProximityCheck() {
    _stopProximityCheck();

    _proximityCheckTimer = Timer.periodic(Duration(seconds: 5), (timer) {
      _checkProximityToDestination();
    });

    _checkProximityToDestination();
  }

  void _stopProximityCheck() {
    _proximityCheckTimer?.cancel();
    _proximityCheckTimer = null;
  }

  void _checkProximityToDestination() async {
    if (!_isNavigating || _userPosition == null) return;

    try {
      final distance = _calculateDistance(
        _userPosition!.lat as double,
        _userPosition!.lng as double,
        widget.destinationLatitude,
        widget.destinationLongitude,
      );

      if (distance <= _proximityThreshold && !_isNearDestination) {
        setState(() {
          _isNearDestination = true;
        });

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
    const double earthRadius = 6371000; // Rayon de la terre en mètres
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
}
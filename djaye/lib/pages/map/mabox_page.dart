import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:geolocator/geolocator.dart' as gl;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mp;
import 'package:http/http.dart' as http;

class MapBoxScreen extends StatefulWidget {
  const MapBoxScreen({super.key});

  @override
  State<MapBoxScreen> createState() => _MapBoxScreenState();
}

class _MapBoxScreenState extends State<MapBoxScreen> {
  mp.MapboxMap? mapboxMapController;
  StreamSubscription? userPositionStream;
  mp.Point? destinationPoint;
  mp.Point? userPoint;
  mp.ViewportState? currentViewportState;
  
  // Identifiants pour les sources et couches de la ligne de route
  final String _routeSourceId = 'route-source-id';
  final String _routeLayerId = 'route-layer-id';
  
  // Votre token d'accès Mapbox
  // final String _accessToken = 'VOTRE_TOKEN_MAPBOX';
  String get _accessToken => dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? '';
  
  @override
  void initState() {
    super.initState();
    _setupPositionTracking();
  }

  @override
  void dispose() {
    userPositionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          mp.MapWidget(
            onMapCreated: _onMapCreated,
            viewport: currentViewportState,
          ),
          Positioned(
            bottom: 16,
            right: 16,
            child: FloatingActionButton(
              onPressed: _navigateToDestination,
              child: Icon(Icons.navigation),
            ),
          ),
        ],
      ),
    );
  }

  void _onMapCreated(mp.MapboxMap controller) async {
    setState(() {
      mapboxMapController = controller;
    });

    mapboxMapController?.location.updateSettings(mp.LocationComponentSettings(
      enabled: true,
      pulsingEnabled: true,
      puckBearingEnabled: true,
    ));
    
    // Définir un point de destination à Calavi
    destinationPoint = mp.Point(
      coordinates: mp.Position(2.3505, 6.4141), // Université d'Abomey-Calavi
    );
    
    // Ajouter un marqueur à la destination
    await _addDestinationMarker();
    
    // Configurer la caméra initiale
    mapboxMapController?.setCamera(mp.CameraOptions(
      zoom: 15,
    ));
  }
  
  Future<void> _addDestinationMarker() async {
    if (mapboxMapController == null || destinationPoint == null) return;
    
    // Créer une annotation point pour la destination
    final pointAnnotationManager = await mapboxMapController!.annotations.createPointAnnotationManager();
    
    // Charger l'image du marqueur
    final markerImage = await loadHQMarkerImage();
    
    // Utiliser le ! pour assurer que destinationPoint n'est pas null
    final options = mp.PointAnnotationOptions(
      geometry: destinationPoint!,
      image: markerImage,
      iconSize: 0.17
    );
    
    // Ajouter l'annotation à la carte
    await pointAnnotationManager.create(options);
  }
  
  void _navigateToDestination() async {
    if (mapboxMapController == null || destinationPoint == null) return;
    
    // Obtenir la position actuelle de l'utilisateur
    final position = await gl.Geolocator.getCurrentPosition();
    userPoint = mp.Point(
      coordinates: mp.Position(position.longitude, position.latitude),
    );
    
    // Obtenir et dessiner l'itinéraire réel entre la position actuelle et la destination
    await _getAndDrawRoute(userPoint!, destinationPoint!);
    
    // Créer un état de viewport pour suivre la position de l'utilisateur
    final followPuckState = mp.FollowPuckViewportState(
      zoom: 16.0,
      bearing: mp.FollowPuckViewportStateBearingHeading(),
      pitch: 45.0,
    );
    
    // Mettre à jour l'état du viewport dans le widget
    setState(() {
      currentViewportState = followPuckState;
    });
  }
  
  Future<void> _getAndDrawRoute(mp.Point origin, mp.Point destination) async {
    try {
      // Convertir les points en coordonnées pour l'API Directions
      final coordinates = [
        [origin.coordinates.lng.toDouble(), origin.coordinates.lat.toDouble()],
        [destination.coordinates.lng.toDouble(), destination.coordinates.lat.toDouble()]
      ];
      
      // Obtenir l'itinéraire depuis l'API Directions
      final routeCoordinates = await getDirections(coordinates);
      
      // Créer une LineString à partir des coordonnées de l'itinéraire
      final List<mp.Position> positions = routeCoordinates
          .map((coord) => mp.Position(coord[0], coord[1]))
          .toList();
      
      // Créer le GeoJSON pour la ligne de route
      final lineString = mp.LineString(coordinates: positions);
      
      // Créer une feature à partir de la ligne
      final feature = mp.Feature(
        id: "route-feature",
        geometry: lineString,
      );
      
      // Vérifier si la source existe déjà
      bool sourceExists = await mapboxMapController!.style.styleSourceExists(_routeSourceId);
      
      if (sourceExists) {
        // Mettre à jour la source GeoJSON existante
        await mapboxMapController!.style.updateGeoJSONSourceFeatures(
          _routeSourceId,
          "route-data-id",
          [feature],
        );
      } else {
        // Convertir les coordonnées en format GeoJSON
        final List<List<num>> routeCoords = positions
            .map((pos) => [pos.lng, pos.lat])
            .toList();
        
        // Créer le GeoJSON comme chaîne de caractères
        final featureJson = jsonEncode({
          "type": "FeatureCollection",
          "features": [
            {
              "type": "Feature",
              "id": "route-feature",
              "geometry": {
                "type": "LineString",
                "coordinates": routeCoords
              }
            }
          ]
        });
        
        // Ajouter une nouvelle source GeoJSON
        await mapboxMapController!.style.addSource(
          mp.GeoJsonSource(
            id: _routeSourceId,
            data: featureJson,
          ),
        );
        
        // Ajouter une couche de ligne pour afficher la route
        await mapboxMapController!.style.addLayer(
          mp.LineLayer(
            id: _routeLayerId,
            sourceId: _routeSourceId,
            lineColor: Colors.blue.value,
            lineWidth: 5.0,
            lineJoin: mp.LineJoin.ROUND,
            lineCap: mp.LineCap.ROUND,
          ),
        );
      }
    } catch (e) {
      debugPrint('Erreur lors du tracé de l\'itinéraire: $e');
    }
  }
  
  Future<List<List<double>>> getDirections(List<List<double>> coordinates) async {
    if (coordinates.length < 2) return [];

    try {
      final coords = coordinates.map((c) => "${c[0]},${c[1]}").join(';');
      final url = Uri.parse(
          'https://api.mapbox.com/directions/v5/mapbox/walking/$coords'
          '?geometries=geojson&access_token=$_accessToken');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['routes'] == null || data['routes'].isEmpty) {
          throw Exception('Aucun itinéraire trouvé');
        }
        return (data['routes'][0]['geometry']['coordinates'] as List)
            .map<List<double>>((c) => [c[0].toDouble(), c[1].toDouble()])
            .toList();
      } else {
        throw Exception('Erreur ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      debugPrint('Erreur directions: $e');
      throw Exception('Impossible de calculer l\'itinéraire');
    }
  }
  Future<void> _setupPositionTracking() async {
    bool serviceEnabled;
    gl.LocationPermission permission;

    serviceEnabled = await gl.Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    permission = await gl.Geolocator.checkPermission();
    if (permission == gl.LocationPermission.denied) {
      permission = await gl.Geolocator.requestPermission();
      if (permission == gl.LocationPermission.denied) {
        return Future.error("Location permissions are denied");
      }
    }

    if (permission == gl.LocationPermission.deniedForever) {
      return Future.error(
          "Location permissions are permantly denied, we cannot request permissions.");
    }

    gl.LocationSettings locationSettings = gl.LocationSettings(
      accuracy: gl.LocationAccuracy.high,
      distanceFilter: 100,
    );

    userPositionStream?.cancel();
    userPositionStream =
        gl.Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((gl.Position? position) {
      if (position != null && mapboxMapController != null) {
        mapboxMapController?.setCamera(mp.CameraOptions(
          zoom: 15,
            center: mp.Point(
                coordinates:
                    mp.Position(position.longitude, position.latitude))));
      }
    });
  }

  Future<Uint8List> loadHQMarkerImage() async {
    var byteData = await rootBundle.load("assets/images/placeholder.png");
    return byteData.buffer.asUint8List();
  }
}
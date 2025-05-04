import 'dart:convert';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

class MapboxService {
  final String _accessToken = dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? '';

  // Méthode pour obtenir un itinéraire entre plusieurs points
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

  // Méthode pour estimer le temps de trajet entre deux points
  Future<String> getEstimatedTime(
      ParcoursEtape start, ParcoursEtape end) async {
    try {
      final url = Uri.parse(
          'https://api.mapbox.com/directions/v5/mapbox/walking/'
          '${start.longitude},${start.latitude};${end.longitude},${end.latitude}?'
          'access_token=$_accessToken');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final durationSeconds = data['routes'][0]['duration'] as num;
        final durationMinutes = (durationSeconds / 60).round();

        if (durationMinutes < 60) {
          return '$durationMinutes min';
        } else {
          final hours = (durationMinutes / 60).floor();
          final mins = durationMinutes % 60;
          return '$hours h ${mins > 0 ? '$mins min' : ''}';
        }
      } else {
        return '-- min';
      }
    } catch (e) {
      debugPrint('Erreur MapboxService.getEstimatedTime: $e');
      return '-- min';
    }
  }

  // Méthode pour obtenir des suggestions d'adresses lors de la saisie
  Future<List<Map<String, dynamic>>> getAddressSuggestions(
      String query, String proximity) async {
    if (query.length < 3) return [];

    try {
      final url = Uri.parse(
          'https://api.mapbox.com/geocoding/v5/mapbox.places/$query.json?'
          'country=bj&'
          'proximity=$proximity&'
          'access_token=$_accessToken');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final features = data['features'] as List;

        return features.map<Map<String, dynamic>>((feature) {
          return {
            'placeName': feature['place_name'],
            'address': feature['text'],
            'longitude': feature['center'][0],
            'latitude': feature['center'][1],
          };
        }).toList();
      } else {
        return [];
      }
    } catch (e) {
      debugPrint('Erreur MapboxService.getAddressSuggestions: $e');
      return [];
    }
  }

  // Méthode pour configurer la carte Mapbox avec un style
  Future<void> setupMapboxMap(MapboxMap mapboxMap) async {
    try {
      // Obtention du contrôleur de la carte
      final MapboxMap map = mapboxMap;

      // Activation des gestes de la carte
      await map.gestures.updateSettings(
        GesturesSettings(
          rotateEnabled: true,
          scrollEnabled: true,
          pitchEnabled: true,
          doubleTapToZoomInEnabled: true,
          doubleTouchToZoomOutEnabled: true,
          quickZoomEnabled: true,
          pinchToZoomEnabled: true,
        ),
      );

      // Configuration du logo
      await map.logo.updateSettings(
        LogoSettings(
          position: OrnamentPosition.BOTTOM_LEFT,
          marginLeft: 8,
          marginBottom: 8,
        ),
      );

      // Configuration de l'échelle
      await map.scaleBar.updateSettings(
        ScaleBarSettings(
          enabled: true,
          position: OrnamentPosition.BOTTOM_RIGHT,
          marginRight: 8,
          marginBottom: 8,
        ),
      );

      // Configuration de la boussole
      await map.compass.updateSettings(
        CompassSettings(
          enabled: true,
          position: OrnamentPosition.TOP_RIGHT,
          marginTop: 8,
          marginRight: 8,
        ),
      );
    } catch (e) {
      debugPrint('Erreur MapboxService.setupMapboxMap: $e');
    }
  }

  // Méthode pour créer un style de carte personnalisé (ex: mode nuit)
  String createCustomStyle(bool isDarkMode) {
    final styleId = isDarkMode ? 'dark-v11' : 'streets-v12';
    return 'mapbox://styles/mapbox/$styleId';
  }

  // Méthode pour ajout de un marqueur personnalisé sur la carte
  Future<void> addMarker({
    required MapboxMap mapboxMap,
    required String id,
    required double latitude,
    required double longitude,
    required Color color,
    String? text,
  }) async {
    try {
      // Créer les données GeoJSON pour le point
      final geojsonData = {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "id": id,
            "properties": {
              "text": text ?? "",
            },
            "geometry": {
              "type": "Point",
              "coordinates": [longitude, latitude]
            }
          }
        ]
      };

      final sourceId = "source-$id";
      final circleLayerId = "circle-layer-$id";
      final textLayerId = "text-layer-$id";

      // Vérifier si la source existe déjà
      bool sourceExists = false;
      try {
        await mapboxMap.style.getSource(sourceId);
        sourceExists = true;
      } catch (_) {
        sourceExists = false;
      }

      if (!sourceExists) {
        // Ajout de la source
        //@erreur
        await mapboxMap.style.addSource(GeoJsonSource(
          id: sourceId,
          data: json.encode(
              geojsonData), // Utilise json.encode pour convertir en String
        ));

        // Ajout de une couche de cercle pour le marqueur
        await mapboxMap.style.addLayer(CircleLayer(
          id: circleLayerId,
          sourceId: sourceId,
          circleRadius: 12,
          circleColor: color.value,
          circleStrokeWidth: 2,
          circleStrokeColor: Colors.white.value,
        ));

        // Ajout de une couche de texte si nécessaire
        if (text != null && text.isNotEmpty) {
          await mapboxMap.style.addLayer({
            "id": "text-layer-$id",
            "type": "symbol",
            "source": "source-$id",
            "layout": {
              "text-field": ["get", "text"],
              "text-size": 12,
              "text-anchor": "center",
              "text-allow-overlap": true
            },
            "paint": {"text-color": "#FFFFFF"}
          } as Layer);
        }
      } else {
        // Mettre à jour la source existante
        GeoJsonSource source =
            await mapboxMap.style.getSource(sourceId) as GeoJsonSource;
        await source.updateGeoJSON(json.encode(geojsonData));

        // Mettre à jour la couleur du cercle
        CircleLayer circleLayer =
            await mapboxMap.style.getLayer(circleLayerId) as CircleLayer;
        //@todo
        // await circleLayer.setCircleColor(color.value);
      }
    } catch (e) {
      debugPrint('Erreur MapboxService.addMarker: $e');
    }
  }

  // Méthode pour ajout de une ligne (route) entre des points
  Future<void> addRoute({
    required MapboxMap mapboxMap,
    required String id,
    required List<List<double>> coordinates,
    required Color color,
    bool dashed = false,
  }) async {
    try {
      // Créer les données GeoJSON pour la ligne
      final geojsonData = {
        "type": "Feature",
        "properties": {},
        "geometry": {"type": "LineString", "coordinates": coordinates}
      };

      final sourceId = "route-source-$id";
      final outlineLayerId = "route-outline-$id";
      final lineLayerId = "route-line-$id";

      // Vérifier si la source existe déjà
      bool sourceExists = false;
      try {
        await mapboxMap.style.getSource(sourceId);
        sourceExists = true;
      } catch (_) {
        sourceExists = false;
      }

      if (!sourceExists) {
        // Ajout de la source
        await mapboxMap.style.addSource(GeoJsonSource(
          id: sourceId,
          data: json.encode(geojsonData),
        ));

        // Ajout d'une couche d'ombre pour la ligne
        await mapboxMap.style.addLayer(LineLayer(
          id: outlineLayerId,
          sourceId: sourceId,
          lineColor: Colors.black.value,
          lineWidth: 6,
          lineOpacity: 0.3,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
        ));

        // Ajout de la ligne principale
        LineLayer lineLayer = LineLayer(
          id: lineLayerId,
          sourceId: sourceId,
          lineColor: color.value,
          lineWidth: 4,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
        );

        // Ajout du motif de ligne pointillée si nécessaire
        if (dashed) {
          lineLayer.lineDasharray = [2, 2];
        }

        await mapboxMap.style.addLayer(lineLayer);
      } else {
        // Mettre à jour la source existante
        GeoJsonSource source =
            await mapboxMap.style.getSource(sourceId) as GeoJsonSource;
        await source.updateGeoJSON(json.encode(geojsonData));

        // Mettre à jour la couleur de la ligne
        LineLayer lineLayer =
            await mapboxMap.style.getLayer(lineLayerId) as LineLayer;
        // @TODO
        // await lineLayer.setLineColor(color.value);
      }
    } catch (e) {
      debugPrint('Erreur MapboxService.addRoute: $e');
    }
  }

  // Méthode pour animer la caméra vers une position spécifique
  Future<void> animateCameraTo({
    required MapboxMap mapboxMap,
    required double latitude,
    required double longitude,
    double zoom = 15.0,
    double bearing = 0.0,
    double pitch = 0.0,
    int duration = 1500,
  }) async {
    try {
      final cameraOptions = CameraOptions(
        center: Point(
          coordinates: Position(longitude, latitude),
        ),
        zoom: zoom,
        bearing: bearing,
        pitch: pitch,
      );

      await mapboxMap.flyTo(
        cameraOptions,
        MapAnimationOptions(duration: duration, startDelay: 0),
      );
    } catch (e) {
      debugPrint('Erreur MapboxService.animateCameraTo: $e');
    }
  }

  // Méthode pour ajuster la caméra pour afficher tous les points d'un parcours
  Future<void> fitBoundsForEtapes({
    required MapboxMap mapboxMap,
    required List<ParcoursEtape> etapes,
    double padding = 50.0,
    bool includeUserLocation = false,
    Position? userPosition,
  }) async {
    try {
      // 1. Collecter toutes les positions à afficher
      final List<Position> positions = [];

      // Ajouter la position utilisateur si disponible et demandée
      if (includeUserLocation && userPosition != null) {
        positions.add(userPosition);
      }

      // Ajouter les positions des étapes
      positions.addAll(
          etapes.map((etape) => Position(etape.longitude, etape.latitude)));

      if (positions.isEmpty) return;

      // 2. Calculer les limites
      num minLng = positions.first.lng;
      num maxLng = positions.first.lng;
      num minLat = positions.first.lat;
      num maxLat = positions.first.lat;

      for (final position in positions) {
        minLng = position.lng < minLng ? position.lng : minLng;
        maxLng = position.lng > maxLng ? position.lng : maxLng;
        minLat = position.lat < minLat ? position.lat : minLat;
        maxLat = position.lat > maxLat ? position.lat : maxLat;
      }

      // 3. Créer les bounds
      final bounds = CoordinateBounds(
        southwest: Point(coordinates: Position(minLng, minLat)),
        northeast: Point(coordinates: Position(maxLng, maxLat)),
        infiniteBounds: false,
      );

      // 4. Configurer le padding
      final edgeInsets = MbxEdgeInsets(
        top: padding,
        left: padding,
        bottom: padding,
        right: padding,
      );

      // 5. Obtenir les options de la caméra
      final cameraOptions = await mapboxMap.cameraForCoordinateBounds(
          bounds,
          edgeInsets,
          0.0, // bearing
          0.0, // pitch
          17.0, // maxZoom
          null // offset
          );

      // 6. Animer la caméra
      await mapboxMap.flyTo(
        cameraOptions,
        MapAnimationOptions(
          duration: 1500,
          startDelay: 0,
        ),
      );
    } catch (e) {
      debugPrint('Erreur fitBounds: $e');
    }
  }

  Future<void> fitBoundsForRoute({
  required MapboxMap mapboxMap,
  required List<List<double>> coordinates,
  double padding = 50.0,
}) async {
  try {
    if (coordinates.isEmpty) return;

    num minLng = coordinates.first[0];
    num maxLng = coordinates.first[0];
    num minLat = coordinates.first[1];
    num maxLat = coordinates.first[1];

    for (final coord in coordinates) {
      minLng = coord[0] < minLng ? coord[0] : minLng;
      maxLng = coord[0] > maxLng ? coord[0] : maxLng;
      minLat = coord[1] < minLat ? coord[1] : minLat;
      maxLat = coord[1] > maxLat ? coord[1] : maxLat;
    }

    final bounds = CoordinateBounds(
      southwest: Point(coordinates: Position(minLng, minLat)),
      northeast: Point(coordinates: Position(maxLng, maxLat)),
      infiniteBounds: false,
    );

    final edgeInsets = MbxEdgeInsets(
      top: padding,
      left: padding,
      bottom: padding,
      right: padding,
    );

    final cameraOptions = await mapboxMap.cameraForCoordinateBounds(
      bounds,
      edgeInsets,
      0.0,
      0.0,
      17.0,
      null,
    );

    await mapboxMap.flyTo(
      cameraOptions,
      MapAnimationOptions(duration: 1500, startDelay: 0),
    );
  } catch (e) {
    debugPrint('Erreur fitBoundsForRoute: $e');
  }
}
}
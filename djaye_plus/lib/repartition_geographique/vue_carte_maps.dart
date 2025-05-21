
import 'package:djaye_plus/pages/add_lieu/location_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:math';
import 'dart:math' show sin, cos, sqrt, atan2;
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';

class SeeallbienwidgetMap extends StatefulWidget {
  const SeeallbienwidgetMap({super.key});

  @override
  State<SeeallbienwidgetMap> createState() => SeeallbienwidgetMapState();
}

class SeeallbienwidgetMapState extends State<SeeallbienwidgetMap> {
 List<Lieu> lieux = [];
  bool isLoading = true;

  final mapController = MapController();
  double latitude = 6.3676953;
  double longitude = 2.4252507;
  double zoomLevel = 15.0;
  
  double minLat = 90.0;
  double maxLat = -90.0;
  double minLng = 180.0;
  double maxLng = -180.0;
  


  void calculateMapCenter() {
    if (lieux.isEmpty) {
      latitude = 6.3676953;
      longitude = 2.4252507;
      zoomLevel = 15.0;
      return;
    }

    if (lieux.length == 1) {
      latitude = lieux.first.position.latitude;
      longitude = lieux.first.position.longitude;
      zoomLevel = 16.0;
      return;
    }

    // Réinitialiser les limites
    minLat = 90.0;
    maxLat = -90.0;
    minLng = 180.0;
    maxLng = -180.0;

    // Calculer les limites de tous les logements
    /*for (var lieu in logements) {
      if (logement.latitude < minLat) minLat = logement.latitude;
      if (logement.latitude > maxLat) maxLat = logement.latitude;
      if (logement.longitude < minLng) minLng = logement.longitude;
      if (logement.longitude > maxLng) maxLng = logement.longitude;
    }*/
    
    // Calculer le centre de la carte
    latitude = (minLat + maxLat) / 2;
    longitude = (minLng + maxLng) / 2;

    // Ajouter une marge pour s'assurer que tous les marqueurs sont visibles
    double latPadding = (maxLat - minLat) * 0.1;
    double lngPadding = (maxLng - minLng) * 0.1;
    
    // Recalculer les limites avec la marge
    minLat -= latPadding;
    maxLat += latPadding;
    minLng -= lngPadding;
    maxLng += lngPadding;
    
    // Calculer la distance maximale en degrés
    double latDist = maxLat - minLat;
    double lngDist = maxLng - minLng;
    
    // Calculer le niveau de zoom approprié
    if (max(latDist, lngDist) < 0.01) {
      zoomLevel = 16.0;
    } else if (max(latDist, lngDist) < 0.05) {
      zoomLevel = 14.0;
    } else if (max(latDist, lngDist) < 0.1) {
      zoomLevel = 13.0;
    } else if (max(latDist, lngDist) < 0.5) {
      zoomLevel = 11.0;
    } else {
      zoomLevel = 10.0;
    }
    
    print('Limites de la carte: Lat($minLat, $maxLat), Lng($minLng, $maxLng)');
    print('Centre calculé: $latitude, $longitude');
    print('Zoom calculé: $zoomLevel');
  }

void centerMapOnAllProperties() {
  calculateMapCenter();
  
  // Création des limites de la carte
  final bounds = LatLngBounds.fromPoints([
    LatLng(minLat, minLng),
    LatLng(maxLat, maxLng),
  ]);
  
  mapController.fitCamera(
    CameraFit.bounds(
      bounds: bounds,
      padding: const EdgeInsets.all(50),
    ),
   // duration: const Duration(milliseconds: 800),
  );
}
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371;

    var dLat = _toRadians(lat2 - lat1);
    var dLon = _toRadians(lon2 - lon1);

    var a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    var c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return R * c;
  }

  double _toRadians(double degree) {
    return degree * (pi / 180);
  }

  double max(double a, double b) => a > b ? a : b;
  




Widget buildCustomMarker(Lieu lieu) {
  final categoryColor = _getCategoryColor(lieu.categorieNom);
  
  return GestureDetector(
    child: SizedBox(
      width: 150,
      height: 70,
      child: Card(
        elevation: 5,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: categoryColor, width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nom du lieu (plus visible)
              Text(
                lieu.nom,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 4),
              // Catégorie avec icône et couleur
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _getCategoryIcon(lieu.categorieNom),
                    size: 12,
                    color: categoryColor,
                  ),
                  SizedBox(width: 4),
                  Text(
                    lieu.categorieNom,
                    style: TextStyle(
                      fontSize: 11,
                      color: categoryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
    onTap: () => _showLieuDetails(context, lieu),
  );
}

// Helper pour les couleurs par catégorie
Color _getCategoryColor(String category) {
  switch (category.toLowerCase()) {
    case 'restaurant': return Colors.red;
    case 'hotel': return Colors.blue;
    case 'bar': return Colors.purple;
    case 'loisir': return Colors.green;
    default: return Colors.orange;
  }
}

// Helper pour les icônes par catégorie
IconData _getCategoryIcon(String category) {
  switch (category.toLowerCase()) {
    case 'restaurant': return Icons.restaurant;
    case 'hotel': return Icons.hotel;
    case 'bar': return Icons.local_bar;
    case 'loisir': return Icons.attractions;
    default: return Icons.place;
  }
}

 void _showLieuDetails(BuildContext context, Lieu lieu) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (context) => Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image principale
          if (lieu.photoCouverture.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                lieu.photoCouverture,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          
          SizedBox(height: 16),
          
          // Titre et catégorie
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getCategoryColor(lieu.categorieNom).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getCategoryIcon(lieu.categorieNom),
                      size: 14,
                      color: _getCategoryColor(lieu.categorieNom),
                    ),
                    SizedBox(width: 4),
                    Text(
                      lieu.categorieNom,
                      style: TextStyle(
                        color: _getCategoryColor(lieu.categorieNom),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          SizedBox(height: 8),
          
          Text(
            lieu.nom,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          SizedBox(height: 12),
          
          // Localisation
          Row(
            children: [
              Icon(Icons.location_on, size: 16, color: Colors.grey),
              SizedBox(width: 4),
              Flexible(
                child: Text(
                  lieu.adresse,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            ],
          ),
          
        
          Spacer(),
          
          // Bouton d'action
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _getCategoryColor(lieu.categorieNom),
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LocationDetailScreen(location: lieu.toMap()),
                  ),
                );
              },
              child: Text('Voir les détails complets'),
            ),
          ),
        ],
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    
    return Stack(
      children: [
        Center(
          child: SizedBox(
            width: MediaQuery.of(context).size.width,
            height: 500,
            child: FlutterMap(
              mapController: mapController,
              options: MapOptions(
                initialCenter: LatLng(latitude, longitude),
                initialZoom: zoomLevel,
                onMapReady: () {
                  mapController.move(LatLng(latitude, longitude), zoomLevel);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.djaye_plus',
                ),
MarkerClusterLayerWidget(
  options: MarkerClusterLayerOptions(
    maxClusterRadius: 120,
    size: const Size(50, 50),
    markers: lieux.map((lieu) {
      return Marker(
        point: LatLng(lieu.position.latitude,lieu.position.longitude),
        width: 150,
        height: 70,
        child: buildCustomMarker(lieu),
      );
    }).toList(),
    builder: (context, markers) {
      return Container(
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Center(
          child: Text(
            markers.length.toString(),
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      );
    },
  

                    polygonOptions: const PolygonOptions(
                      borderColor: Colors.blueAccent,
                      color: Colors.black12,
                      borderStrokeWidth: 3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
         Positioned(
          bottom: 20,
          right: 20,
          child: FloatingActionButton(
            heroTag: "centerMapBtn",
            onPressed: centerMapOnAllProperties,
            tooltip: "Voir tous les logements",
            child: Icon(Icons.center_focus_strong),
          ),
        ),
        if (isLoading)
          Container(
            width: MediaQuery.of(context).size.width,
            height: 500, 
            color: Colors.black12,
            child: Center(
              child: CircularProgressIndicator(),
            ),
          ),
        if (!isLoading && lieux.isEmpty)  
          SizedBox(
            width: MediaQuery.of(context).size.width,
            height: 500,
            child: Center(
              child: Text(
                "Aucun lieu disponible",
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
      ],
    );
  }}
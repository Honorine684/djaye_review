import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class Pickmaps extends StatefulWidget {
  final void Function(Map<String, dynamic> data) onDataChanged;
  final Map<String, dynamic>? initialData;

  const Pickmaps({
    super.key,
    required this.onDataChanged,
    this.initialData,
  });

  @override
  State<Pickmaps> createState() => _PickmapsState();
}

class _PickmapsState extends State<Pickmaps>
    with SingleTickerProviderStateMixin {
  late double latitude;
  late double longitude;
  late String locationAddress;
  final TextEditingController searchController = TextEditingController();
  final MapController _mapController = MapController();
  final double _zoomLevel = 15;
  List<Map<String, dynamic>> nearbyPlaces = [];
  bool isLoading = false;
  double markerSize = 40;

  @override
  void initState() {
    super.initState();
    latitude = widget.initialData?['latitude'] ?? 6.3676953;
    longitude = widget.initialData?['longitude'] ?? 2.4252507;
    locationAddress =
        widget.initialData?['adresse'] ?? "Adresse choisie apparaîtra ici";

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchNearbyLeisurePlaces();
      }
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> getAddress(String query) async {
    if (query.isEmpty) return [];
    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeQueryComponent(query)}&countrycodes=BJ&limit=10&addressdetails=1&accept-language=fr',
        ),
        headers: {'User-Agent': 'djaye_plus'},
      );

      setState(() {
        isLoading = false;
      });

      if (response.statusCode == 200) {
        final results = json.decode(response.body) as List;
        if (results.isEmpty) return [];

        return results
            .map((item) => {
                  'adresse': item['display_name'],
                  'latitude': double.parse(item['lat']),
                  'longitude': double.parse(item['lon']),
                  'type': item['type'] ?? 'place',
                  'city': item['address']?['city'] ??
                      item['address']?['town'] ??
                      item['address']?['village'] ??
                      '',
                })
            .toList();
      }
      return [];
    } catch (e) {
      print("Erreur de recherche: $e");
      setState(() {
        isLoading = false;
      });
      return [];
    }
  }

  Future<void> _fetchNearbyLeisurePlaces() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
            'https://nominatim.openstreetmap.org/search?format=json&lat=$latitude&lon=$longitude&radius=0.5&amenity=cinema|theatre|park|restaurant|bar|cafe&leisure=park|beach_resort'),
        headers: {'User-Agent': 'djaye_plus'},
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final results = json.decode(response.body) as List;
        setState(() {
          nearbyPlaces = results
              .map((item) => {
                    'nom': item['display_name'],
                    'latitude': double.parse(item['lat']),
                    'longitude': double.parse(item['lon']),
                    'type': item['type'] ?? 'amenity',
                  })
              .toList();
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      print("Erreur lieux proches: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> reverseGeocode(double lat, double lon) async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
            'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon&zoom=18&addressdetails=1&accept-language=fr'),
        headers: {'User-Agent': 'djaye_plus'},
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          locationAddress = data['display_name'];
          isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Position sélectionnée: ${locationAddress.split(',').first}'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      print("Erreur reverse geocoding: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  Widget _buildMarkerIcon(String type) {
    switch (type.toLowerCase()) {
      case 'cinema':
        return const Icon(Icons.movie, color: Colors.purple, size: 30);
      case 'park':
      case 'leisure':
        return const Icon(Icons.park, color: Colors.green, size: 30);
      case 'restaurant':
        return const Icon(Icons.restaurant, color: Colors.orange, size: 30);
      case 'bar':
      case 'pub':
        return const Icon(Icons.local_bar, color: Colors.amber, size: 30);
      case 'cafe':
        return const Icon(Icons.local_cafe, color: Colors.brown, size: 30);
      case 'beach_resort':
        return const Icon(Icons.beach_access, color: Colors.blue, size: 30);
      default:
        return const Icon(Icons.place, color: Colors.blue, size: 30);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.9,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(latitude, longitude),
              initialZoom: _zoomLevel,
              onTap: (_, latLng) async {
                if (!mounted) return;

                setState(() {
                  latitude = latLng.latitude;
                  longitude = latLng.longitude;
                  markerSize = 60;
                });

                await reverseGeocode(latitude, longitude);
                await _fetchNearbyLeisurePlaces();

                if (mounted) {
                  Future.delayed(const Duration(milliseconds: 300), () {
                    if (mounted) {
                      setState(() {
                        markerSize = 40;
                      });
                    }
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.djaye_plus',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(latitude, longitude),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: markerSize),
                      duration: const Duration(milliseconds: 300),
                      builder: (context, size, child) {
                        return Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: size,
                        );
                      },
                    ),
                  ),
                ],
              ),
              MarkerLayer(
                markers: nearbyPlaces
                    .map((place) => Marker(
                          point: LatLng(place['latitude'], place['longitude']),
                          child: _buildMarkerIcon(place['type']),
                        ))
                    .toList(),
              ),
            ],
          ),

          // Zone de recherche
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Card(
              elevation: 4,
              child: TypeAheadField<Map<String, dynamic>>(
                controller: searchController,
                suggestionsCallback: getAddress,
                itemBuilder: (context, suggestion) => ListTile(
                  leading: _buildMarkerIcon(suggestion['type']),
                  title: Text(
                    suggestion['adresse'].split(',').take(2).join(','),
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    suggestion['city'].isNotEmpty
                        ? suggestion['city']
                        : suggestion['adresse'].split(',').length > 2
                            ? suggestion['adresse'].split(',')[2].trim()
                            : '',
                  ),
                ),
                onSelected: (suggestion) {
                  setState(() {
                    latitude = suggestion['latitude'];
                    longitude = suggestion['longitude'];
                    locationAddress = suggestion['adresse'];
                    _mapController.move(LatLng(latitude, longitude), 16);
                  });
                  _fetchNearbyLeisurePlaces();
                },
                builder: (context, controller, focusNode) => TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: InputDecoration(
                    hintText: 'Rechercher un lieu au Bénin...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 1),
                          )
                        : null,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
          ),

          // Adresse sélectionnée
          Positioned(
            bottom: 90,
            left: 20,
            right: 20,
            child: Card(
              elevation: 3,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  locationAddress,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),

          // Loader
          if (isLoading)
            Positioned(
              bottom: 150,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Chargement des données...',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),

          // Bouton de validation
          Positioned(
            bottom: 20,
            right: 20,
            child:FloatingActionButton(
  onPressed: () {
    // Extraire l'adresse principale (sans la ville et le pays)
    String mainAddress = _extractAddressFromFull(locationAddress);
    String cityName = _extractCityFromAddress(locationAddress);
    
    final addressDetails = {
      'latitude': latitude,
      'longitude': longitude,
      'adresse': mainAddress, // Adresse principale
      'ville': cityName, // Ville extraite
      'quartier': _extractQuartierFromAddress(locationAddress),
      'adresseComplete': locationAddress, // Adresse complète pour référence
    };

    print("Données envoyées: $addressDetails"); // Pour debug
    
    widget.onDataChanged(addressDetails);
    Navigator.pop(context);
  },
  child: const Icon(Icons.check),
),
          ),
        ],
      ),
    );
  }

  String _extractCityFromAddress(String address) {
    List<String> parts = address.split(',');

    if (parts.length >= 3) {
      final cityIndex = parts.length > 3 ? parts.length - 3 : parts.length - 2;
      return parts[cityIndex].trim();
    }
    return "";
  }
  String _extractQuartierFromAddress(String address) {
  final parts = address.split(',');
  if (parts.length > 1) return parts[0].trim(); 
  return '';
}
String _extractMainAddress(String fullAddress) {
  List<String> parts = fullAddress.split(',');
  
  if (parts.isEmpty) return fullAddress;
  
  // Enlever les parties qui sont clairement ville/pays
  List<String> addressParts = [];
  final excludeKeywords = ['bénin', 'benin', 'ouest africain', 'afrique'];
  final cityKeywords = ['cotonou', 'porto-novo', 'parakou', 'abomey', 'bohicon'];
  
  for (int i = 0; i < parts.length && addressParts.length < 2; i++) {
    String part = parts[i].trim().toLowerCase();
    
    bool isExcluded = excludeKeywords.any((keyword) => part.contains(keyword));
    bool isCity = cityKeywords.any((keyword) => part.contains(keyword));
    
    if (!isExcluded && !isCity) {
      addressParts.add(parts[i].trim());
    }
  }
  
  return addressParts.isNotEmpty ? addressParts.join(', ') : parts.first.trim();
}
String _extractAddressFromFull(String fullAddress) {
  List<String> parts = fullAddress.split(',');
  
  // Prendre les 2-3 premières parties comme adresse principale
  if (parts.length >= 2) {
    return parts.take(2).join(', ').trim();
  }
  
  return fullAddress;
}


}

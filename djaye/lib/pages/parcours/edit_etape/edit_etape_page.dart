import 'dart:io';

import 'package:djaye/ai/services/ai_parcours_service.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mp;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dart:math';

class EditEtapePage extends StatefulWidget {
  final String moodTag;
  final ParcoursEtape etape;
  final Function(ParcoursEtape) onUpdate;

  const EditEtapePage({
    Key? key,
    required this.moodTag,
    required this.etape,
    required this.onUpdate,
  }) : super(key: key);

  @override
  _EditEtapePageState createState() => _EditEtapePageState();
}

class _EditEtapePageState extends State<EditEtapePage> {
  late TextEditingController _searchController;
  late TextEditingController _titreController;
  late TextEditingController _descriptionController;
  late TextEditingController _heureController;
  late TextEditingController _prixController;

  mp.MapboxMap? _mapboxMap;
  final MapboxService _mapboxService = MapboxService();
  final PlaceService _placeService = PlaceService();

  List<Map<String, dynamic>> _firebaseResults = [];
  bool _isLoading = false;
  Timer? _debounce;
  bool _mapInitialized = false;

  double _selectedLatitude = 0;
  double _selectedLongitude = 0;
  String _selectedLieu = '';
  String _selectedAdresse = '';
  String _selectedId = '';
  String _selectedCategorieId = '';
  String _selectedCategorieNom = '';

  String _selectedImageUrl = '';
  List<String> _selectedTags = [];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _titreController = TextEditingController(text: widget.etape.titre);
    _descriptionController =
        TextEditingController(text: widget.etape.description);
    _heureController = TextEditingController(text: widget.etape.heure);
    _prixController = TextEditingController(text: widget.etape.prix.toString());

    _selectedLatitude = widget.etape.latitude;
    _selectedLongitude = widget.etape.longitude;
    _selectedLieu = widget.etape.lieu;
    _selectedAdresse = widget.etape.adresse;

    _loadRecommendedPlaces();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _titreController.dispose();
    _descriptionController.dispose();
    _heureController.dispose();
    _prixController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadRecommendedPlaces() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final docs = await _placeService.getLieuxByMood(widget.moodTag, limit: 5);

      setState(() {
        _firebaseResults = _processFirebaseDocs(docs);
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des lieux recommandés: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _processFirebaseDocs(List<DocumentSnapshot> docs) {
    return docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final GeoPoint? position = data['position'];

      return {
        'id': doc.id,
        'name': data['nom'] ?? 'Sans nom',
        'description': data['description'] ?? '',
        'address': data['adresse'] ?? '',
        'city': data['ville'] ?? '',
        'latitude': position?.latitude ?? 0.0,
        'longitude': position?.longitude ?? 0.0,
        'image': data['photoCouverture'] ?? '',
        'categorieId': data['categorieId'] ?? '',
        'categorieNom': data['categorieNom'] ?? 'Lieu',
        'prix': data['prixEntree'] ?? 0,
        'tags': data['tags'] ?? [],
        'source': 'firebase',
      };
    }).toList();
  }

  void _onSearchTextChanged(String text) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (text.length >= 2) {
        _searchPlaces(text);
      } else if (text.isEmpty) {
        _loadRecommendedPlaces();
      } else {
        setState(() {
          _firebaseResults = [];
        });
      }
    });
  }

  Future<void> _searchPlaces(String query) async {
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final docs = await _placeService.searchLieuxByText(query);
      final firebaseResults = _processFirebaseDocs(docs);

      /*  final mapboxResults = await _mapboxService.getAddressSuggestions(
        query,
        '$_selectedLongitude,$_selectedLatitude',
      ); */

      setState(() {
        _firebaseResults = firebaseResults;
        /*  _searchResults = mapboxResults.map((place) {
          return {
            ...place,
            'source': 'mapbox'
          };
        }).toList(); */
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur de recherche: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _selectFirebasePlace(Map<String, dynamic> place) {
    setState(() {
      _selectedLatitude = place['latitude'];
      _selectedLongitude = place['longitude'];
      _selectedLieu = place['name'];
      _selectedAdresse = place['address'] +
          (place['city'].isNotEmpty ? ', ${place["city"]}' : '');
      _selectedId = place['id'];
      _selectedCategorieId = place['categorieId'];
      _selectedCategorieNom = place['categorieNom'];
      _searchController.text = place['name'];

      _titreController.text = place['name'];
      _descriptionController.text = place['description'];
      _prixController.text = place['prix'].toString();

      _selectedImageUrl = place['image'];

      List<String> tags = [];

      try{
        tags = (place['tags'] as List).map((e) => e.toString()).toList();
        _selectedTags = tags;
      }catch(e){
        print("Tags n'est pas une liste");
      }
      _firebaseResults = [];
    });

    if (_mapInitialized && _mapboxMap != null) {
      _updateSelectedMarker();
      _animateCameraToLocation();
    }
  }

  /* void _selectMapboxPlace(Map<String, dynamic> place) {
    setState(() {
      _selectedLatitude = place['latitude'];
      _selectedLongitude = place['longitude'];
      _selectedLieu = place['address'];
      _selectedAdresse = place['placeName'];
      _selectedId = '';
      _selectedCategorieId = '';
      _selectedCategorieNom = '';
      _searchController.text = place['address'];
      _searchResults = [];
      _firebaseResults = [];
    });
    
    if (_mapInitialized && _mapboxMap != null) {
      _updateSelectedMarker();
      _animateCameraToLocation();
    }
  } */

  void _updateSelectedMarker() async {
    if (_mapboxMap == null) return;

    try {
      final style = _mapboxMap!.style;

      try {
        if (await style.styleSourceExists("selected-place-source")) {
          await style.removeStyleSource("selected-place-source");
        }
        if (await style.styleLayerExists("selected-place-circle")) {
          await style.removeStyleLayer("selected-place-circle");
        }
      } catch (e) {
        print("Erreur lors de la suppression des marqueurs: $e");
      }

      await _mapboxService.addMarker(
        mapboxMap: _mapboxMap!,
        id: "selected-place",
        latitude: _selectedLatitude,
        longitude: _selectedLongitude,
        color: DjayeColors.primary,
      );
    } catch (e) {
      print("Erreur lors de l'ajout du marqueur: $e");
    }
  }

  void _animateCameraToLocation() {
    if (_mapboxMap == null) return;

    try {
      _mapboxService.animateCameraTo(
        mapboxMap: _mapboxMap!,
        latitude: _selectedLatitude,
        longitude: _selectedLongitude,
        zoom: 15.0,
      );
    } catch (e) {
      print("Erreur lors de l'animation de la caméra: $e");
    }
  }

  void _onMapCreated(mp.MapboxMap mapboxMap) {
    _mapboxMap = mapboxMap;
  }

  void _onStyleLoaded(mp.StyleLoadedEventData data) {
    setState(() {
      _mapInitialized = true;
    });

    if (_mapboxMap != null) {
      _updateSelectedMarker();
    }
  }

  void _saveChanges() {
    final updatedEtape = ParcoursEtape(
      id: widget.etape.id,
      titre: _titreController.text,
      description: _descriptionController.text,
      lieu: _selectedLieu,
      adresse: _selectedAdresse,
      latitude: _selectedLatitude,
      longitude: _selectedLongitude,
      prix: double.tryParse(_prixController.text) ?? widget.etape.prix,
      heure: _heureController.text,
      imageUrl: _selectedImageUrl,
      tags: _selectedTags,
      icon: AIParcoursService().getIconForCategory(_selectedCategorieNom),
    );

    widget.onUpdate(updatedEtape);

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Modifier l\'étape'),
        backgroundColor: DjayeColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.check),
            onPressed: _saveChanges,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.black12 : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Rechercher un lieu...',
                    prefixIcon: Icon(Icons.search),
                    suffixIcon: _isLoading
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _firebaseResults = [];
                                  });
                                  _loadRecommendedPlaces();
                                },
                              )
                            : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: DjayeColors.primary,
                        width: 2,
                      ),
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                    fillColor: isDarkMode ? Colors.grey.shade800 : Colors.white,
                    filled: true,
                  ),
                  onChanged: _onSearchTextChanged,
                ),

                /* if (_firebaseResults.isNotEmpty || _searchResults.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _showFirebaseResults = true;
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: _showFirebaseResults 
                                      ? DjayeColors.primary 
                                      : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Text(
                                'Lieux Djaye (${_firebaseResults.length})',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _showFirebaseResults
                                    ? DjayeColors.primary
                                    : Colors.grey.shade600,
                                  fontWeight: _showFirebaseResults
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _showFirebaseResults = false;
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: !_showFirebaseResults 
                                      ? DjayeColors.primary 
                                      : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Text(
                                'Autres lieux (${_searchResults.length})',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: !_showFirebaseResults
                                    ? DjayeColors.primary
                                    : Colors.grey.shade600,
                                  fontWeight: !_showFirebaseResults
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ), */
              ],
            ),
          ),

          /* if (_showFirebaseResults && _firebaseResults.isNotEmpty)
            Container(
              height: min(size.height * 0.4, _firebaseResults.length * 90.0),
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.grey.shade900 : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ListView.builder(
                itemCount: _firebaseResults.length,
                itemBuilder: (context, index) {
                  final place = _firebaseResults[index];
                  return _buildFirebasePlaceItem(place);
                },
              ),
            ),
          
          
          if (!_showFirebaseResults && _searchResults.isNotEmpty)
            Container(
              height: min(size.height * 0.4, _searchResults.length * 72.0),
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.grey.shade900 : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ListView.builder(
                itemCount: _searchResults.length,
                itemBuilder: (context, index) {
                  final place = _searchResults[index];
                  return _buildMapboxPlaceItem(place);
                },
              ),
            ), */

          if (_firebaseResults.isNotEmpty)
            Container(
              height: min(size.height * 0.4, _firebaseResults.length * 90.0),
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.grey.shade900 : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ListView.builder(
                itemCount: _firebaseResults.length,
                itemBuilder: (context, index) {
                  final place = _firebaseResults[index];
                  return _buildFirebasePlaceItem(place);
                },
              ),
            ),
          Expanded(
            child: (_firebaseResults.isEmpty)
                ? Column(
                    children: [
                      Expanded(
                        flex: 3,
                        child: mp.MapWidget(
                          key: ValueKey("editMapWidget"),
                          cameraOptions: mp.CameraOptions(
                            center: mp.Point(
                              coordinates: mp.Position(
                                _selectedLongitude,
                                _selectedLatitude,
                              ),
                            ),
                            zoom: 14.0,
                          ),
                          styleUri: isDarkMode
                              ? mp.MapboxStyles.DARK
                              : mp.MapboxStyles.MAPBOX_STREETS,
                          onMapCreated: _onMapCreated,
                          onStyleLoadedListener: _onStyleLoaded,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: DjayeColors.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: DjayeColors.primary.withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.place,
                                      color: DjayeColors.primary,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _selectedLieu,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            _selectedAdresse,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isDarkMode
                                                  ? Colors.grey.shade300
                                                  : Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 16),
                              TextField(
                                controller: _titreController,
                                decoration: InputDecoration(
                                  labelText: 'Titre de l\'étape',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  prefixIcon: Icon(Icons.title),
                                ),
                              ),
                              SizedBox(height: 12),
                              TextField(
                                controller: _descriptionController,
                                decoration: InputDecoration(
                                  labelText: 'Description',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  prefixIcon: Icon(Icons.description),
                                ),
                                maxLines: 2,
                              ),
                              SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _heureController,
                                      decoration: InputDecoration(
                                        labelText: 'Heure',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        prefixIcon: Icon(Icons.access_time),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _prixController,
                                      decoration: InputDecoration(
                                        labelText: 'Prix (FCFA)',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        prefixIcon: Icon(Icons.money),
                                      ),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildFirebasePlaceItem(Map<String, dynamic> place) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _selectFirebasePlace(place),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              if (place['image'] != null && place['image'].isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    place['image'],
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 70,
                      height: 70,
                      color: Colors.grey.shade300,
                      child:
                          Icon(Icons.image_not_supported, color: Colors.grey),
                    ),
                  ),
                )
              else
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.place, color: DjayeColors.primary),
                ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place['name'],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding:
                              EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: DjayeColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            place['categorieNom'],
                            style: TextStyle(
                              fontSize: 10,
                              color: DjayeColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text(
                      place['address'] +
                          (place['city'].isNotEmpty
                              ? ', ${place["city"]}'
                              : ''),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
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
    );
  }

  /*  Widget _buildMapboxPlaceItem(Map<String, dynamic> place) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.grey.shade200,
        child: Icon(Icons.map, color: Colors.blue),
      ),
      title: Text(place['address']),
      subtitle: Text(place['placeName']),
      onTap: () => _selectMapboxPlace(place),
    );
  } */
}

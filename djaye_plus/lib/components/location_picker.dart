import 'package:djaye_plus/components/pick_maps.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LocationPicker extends StatefulWidget {
  final Function(Map<String, dynamic>) onLocationSelected;
  final Map<String, dynamic>? initialLocation;

  const LocationPicker({
    super.key,
    required this.onLocationSelected,
    this.initialLocation,
  });

  @override
  _LocationPickerState createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  bool _isExistingLocation = true;
  Map<String, dynamic>? _selectedLocation;
  Map<String, dynamic>? _customLocation;
  final TextEditingController _adresseController = TextEditingController();
  final TextEditingController _villeController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null) {
      _selectedLocation = widget.initialLocation;
      _isExistingLocation = widget.initialLocation!['lieuId'] != null;
      
      if (!_isExistingLocation && widget.initialLocation!['adresse'] != null) {
        _adresseController.text = widget.initialLocation!['adresse'];
        _villeController.text = widget.initialLocation!['ville'] ?? '';
        _customLocation = widget.initialLocation;
      }
    }
  }

void _selectExistingLocation(Map<String, dynamic> location) {
    // Récupération des coordonnées depuis le GeoPoint ou les champs séparés
    double? latitude;
    double? longitude;
    
    // Vérifier d'abord s'il y a un champ 'position' de type GeoPoint
    if (location['position'] != null && location['position'] is GeoPoint) {
      GeoPoint geoPoint = location['position'] as GeoPoint;
      latitude = geoPoint.latitude;
      longitude = geoPoint.longitude;
      print("Coordonnées récupérées depuis GeoPoint: lat=$latitude, lng=$longitude");
    }
    // Sinon, vérifier les champs séparés latitude/longitude
    else if (location['latitude'] != null && location['longitude'] != null) {
      latitude = location['latitude'] is double 
          ? location['latitude'] 
          : double.tryParse(location['latitude'].toString());
      longitude = location['longitude'] is double 
          ? location['longitude'] 
          : double.tryParse(location['longitude'].toString());
      print("Coordonnées récupérées depuis champs séparés: lat=$latitude, lng=$longitude");
    }
    // Dernière tentative avec les coordonnées par défaut si rien n'est trouvé
    else {
      print("Aucune coordonnée trouvée pour ce lieu, utilisation de coordonnées par défaut");
      // Coordonnées par défaut pour Cotonou, Bénin
      latitude = 6.3573;
      longitude = 2.4176;
    }

    setState(() {
      _selectedLocation = {
        'lieuId': location['id'],
        'lieuNom': location['nom'],
        'latitude': latitude,
        'longitude': longitude,
        'adresse': location['adresse'],
        'ville': location['ville'],
      };
    });
    
    print("Lieu sélectionné: $_selectedLocation");
    widget.onLocationSelected(_selectedLocation!);
  }

  void _selectCustomLocation(Map<String, dynamic> location) {
    setState(() {
      _customLocation = {
        'lieuId': '',
        'lieuNom': '',
        'latitude': location['latitude'],
        'longitude': location['longitude'],
        'adresse': location['adresse'],
        'ville': location['ville'],
        'position': location['position'] // Garder le GeoPoint si fourni
      };
      _adresseController.text = location['adresse'] ?? '';
      _villeController.text = location['ville'] ?? '';
    });
    
    print("Lieu personnalisé sélectionné: $_customLocation");
    widget.onLocationSelected(_customLocation!);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context); 
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tab switcher
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isExistingLocation = true;
                    });
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _isExistingLocation
                          ? theme.colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Center(
                      child: Text(
                        'Lieu existant',
                        style: TextStyle(
                          color: _isExistingLocation
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isExistingLocation = false;
                    });
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: !_isExistingLocation
                          ? theme.colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Center(
                      child: Text(
                        'Nouveau lieu',
                        style: TextStyle(
                          color: !_isExistingLocation
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20),

        // Content based on selected tab
        if (_isExistingLocation)
          _buildExistingLocationPicker()
        else
          _buildCustomLocationPicker(theme), // On passe le thème ici
      ],
    );
  }

  Widget _buildExistingLocationPicker() {
    final theme = Theme.of(context); // Récupération du thème ici aussi
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sélectionnez un lieu existant',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: theme.colorScheme.onSurface,
          ),
        ),
        SizedBox(height: 12),
        
        // Barre de recherche
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Rechercher un lieu...',
            prefixIcon: Icon(Icons.search, color: theme.colorScheme.onSurface.withOpacity(0.6)),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            filled: true,
            fillColor: theme.colorScheme.surfaceContainerHighest,
          ),
          onChanged: (value) {
            setState(() {
              _searchQuery = value.toLowerCase();
            });
          },
        ),
        SizedBox(height: 12),
        
        Container(
          height: 250,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('lieux').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }

              final locations = snapshot.data?.docs ?? [];
              
              // Filtrage des lieux selon la recherche
              final filteredLocations = locations.where((location) {
                final data = location.data() as Map<String, dynamic>;
                final nom = data['nom']?.toString().toLowerCase() ?? '';
                final adresse = data['adresse']?.toString().toLowerCase() ?? '';
                final ville = data['ville']?.toString().toLowerCase() ?? '';
                
                return nom.contains(_searchQuery) || 
                       adresse.contains(_searchQuery) || 
                       ville.contains(_searchQuery);
              }).toList();
              
              if (filteredLocations.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 48, color: theme.colorScheme.onSurface.withOpacity(0.5)),
                      SizedBox(height: 8),
                      Text(
                        _searchQuery.isEmpty 
                            ? 'Aucun lieu disponible'
                            : 'Aucun résultat trouvé',
                        style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: filteredLocations.length,
                itemBuilder: (context, index) {
                  final location = filteredLocations[index];
                  final data = location.data() as Map<String, dynamic>;
                  
                  // Ajouter l'ID du document
                  data['id'] = location.id;
                  
                  // S'assurer que les coordonnées sont disponibles
                  if (data['position'] != null && data['position'] is GeoPoint) {
                    GeoPoint geoPoint = data['position'] as GeoPoint;
                    data['latitude'] = geoPoint.latitude;
                    data['longitude'] = geoPoint.longitude;
                  }
                  
                  // Debug pour voir les données
                  print("Données du lieu ${data['nom']}: latitude=${data['latitude']}, longitude=${data['longitude']}, position=${data['position']}");

                  final isSelected = _selectedLocation != null && 
                                    _selectedLocation!['lieuId'] == location.id;

                  return Container(
                    margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    decoration: BoxDecoration(
                      color: isSelected 
                          ? theme.colorScheme.primary.withOpacity(0.1)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected 
                            ? theme.colorScheme.primary 
                            : theme.colorScheme.outline.withOpacity(0.2),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        backgroundImage: data['photoCouverture'] != null && 
                                         data['photoCouverture'].isNotEmpty
                            ? NetworkImage(data['photoCouverture'])
                            : null,
                        child: data['photoCouverture'] == null || 
                               data['photoCouverture'].isEmpty
                            ? Icon(Icons.place, color: theme.colorScheme.onSurface)
                            : null,
                      ),
                      title: Text(
                        data['nom'] ?? 'Sans nom',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data['adresse'] ?? data['ville'] ?? 'Adresse inconnue',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                          // Afficher les coordonnées pour debug
                          if (data['latitude'] != null && data['longitude'] != null)
                            Text(
                              'Lat: ${data['latitude']?.toStringAsFixed(4)}, Lng: ${data['longitude']?.toStringAsFixed(4)}',
                              style: TextStyle(
                                fontSize: 10,
                                color: theme.colorScheme.onSurface.withOpacity(0.4),
                              ),
                            ),
                        ],
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: theme.colorScheme.primary,
                            )
                          : null,
                      onTap: () => _selectExistingLocation(data),
                    ),
                  );
                },
              );
            },
          ),
        ),
          
        if (_selectedLocation != null && _isExistingLocation)
          Container(
            margin: EdgeInsets.only(top: 16),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.primary.withOpacity(0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: theme.colorScheme.primary,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lieu sélectionné:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _selectedLocation!['lieuNom'],
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        _selectedLocation!['adresse'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCustomLocationPicker(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Définir un nouvel emplacement',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: theme.colorScheme.onSurface,
          ),
        ),
        SizedBox(height: 12),
        
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: theme.colorScheme.primary.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withOpacity(0.1),
                blurRadius: 6,
                offset: Offset(0, 3),
              )
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Container(
                    color: theme.colorScheme.surfaceContainerLow,
                    child: GridView.builder(
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 8,
                      ),
                      itemCount: 64,
                      physics: NeverScrollableScrollPhysics(),
                      itemBuilder: (context, index) {
                        return Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: theme.colorScheme.outline
                                  .withOpacity(0.1),
                              width: 0.5,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              // Contenu de la carte interactive
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.map,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Appuyez pour sélectionner un emplacement',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Choisissez l\'adresse sur la carte interactive',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    SizedBox(height: 20),
                    ElevatedButton.icon(
                      icon: Icon(Icons.touch_app, color: theme.colorScheme.onPrimary),
                      label: Text('Ouvrir la carte'),
                      onPressed: () {
                        showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) {
                              return Pickmaps(
                                initialData: _customLocation != null
                                    ? {
                                        'latitude': _customLocation!['latitude'],
                                        'longitude': _customLocation!['longitude'],
                                        'adresse': _customLocation!['adresse'],
                                        'ville': _customLocation!['ville'],
                                      }
                                    : null,
                                onDataChanged: (data) {
                                  _selectCustomLocation(data);
                                },
                              );
                            });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        padding: EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 24),
        if (_customLocation != null && _customLocation!.isNotEmpty) ...[
          AnimatedOpacity(
            opacity: _customLocation!.isNotEmpty ? 1.0 : 0.0,
            duration: Duration(milliseconds: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Emplacement sélectionné',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 12),
                TextFormField(
                  controller: _adresseController,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                  decoration: InputDecoration(
                    labelText: 'Adresse',
                    prefixIcon: Icon(Icons.location_on,
                        color:
                            theme.colorScheme.onSurface.withOpacity(0.6)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: theme.dividerTheme.color!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: theme.colorScheme.primary, width: 2),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    labelStyle: TextStyle(
                        color:
                            theme.colorScheme.onSurface.withOpacity(0.6)),
                  ),
                  readOnly: true,
                ),
                SizedBox(height: 16),
                TextFormField(
                  controller: _villeController,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                  decoration: InputDecoration(
                    labelText: 'Ville',
                    prefixIcon: Icon(Icons.location_city,
                        color:
                            theme.colorScheme.onSurface.withOpacity(0.6)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: theme.dividerTheme.color!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: theme.colorScheme.primary, width: 2),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    labelStyle: TextStyle(
                        color:
                            theme.colorScheme.onSurface.withOpacity(0.6)),
                  ),
                  readOnly: true,
                ),
              ],
            ),
          ),
        
          if (_customLocation != null)
            Container(
              margin: EdgeInsets.only(top: 16),
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.primary.withOpacity(0.5),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: theme.colorScheme.primary,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nouvel emplacement défini',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          _customLocation!['adresse'] ?? '',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
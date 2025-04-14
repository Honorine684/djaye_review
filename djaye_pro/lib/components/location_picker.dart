import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/pages/add_lieu/add_lieu.dart';
import 'package:djaye_pro/components/pick_maps.dart';

class LocationPicker extends StatefulWidget {
  final Function(Map<String, dynamic>) onLocationSelected;
  final Map<String, dynamic>? initialLocation;

  const LocationPicker({
    Key? key,
    required this.onLocationSelected,
    this.initialLocation,
  }) : super(key: key);

  @override
  _LocationPickerState createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  bool _isExistingLocation = true;
  Map<String, dynamic>? _selectedLocation;
  Map<String, dynamic>? _customLocation;
  bool _isLoading = false;
  final TextEditingController _adresseController = TextEditingController();
  final TextEditingController _villeController = TextEditingController();
  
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
    setState(() {
      _selectedLocation = {
        'lieuId': location['id'],
        'lieuNom': location['nom'],
        'latitude': location['latitude'],
        'longitude': location['longitude'],
        'adresse': location['adresse'],
        'ville': location['ville'],
      };
    });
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
      };
      _adresseController.text = location['adresse'];
      _villeController.text = location['ville'];
    });
    widget.onLocationSelected(_customLocation!);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tab switcher
        Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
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
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Center(
                      child: Text(
                        'Lieu existant',
                        style: TextStyle(
                          color: _isExistingLocation
                              ? Colors.white
                              : Colors.black87,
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
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Center(
                      child: Text(
                        'Nouveau lieu',
                        style: TextStyle(
                          color: !_isExistingLocation
                              ? Colors.white
                              : Colors.black87,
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
          _buildCustomLocationPicker(),
      ],
    );
  }

  Widget _buildExistingLocationPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sélectionnez un lieu existant',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        SizedBox(height: 12),
        Container(
          height: 250,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('lieux').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Erreur: ${snapshot.error}'),
                );
              }

              final locations = snapshot.data?.docs ?? [];
              
              if (locations.isEmpty) {
                return Center(
                  child: Text('Aucun lieu disponible'),
                );
              }

              return ListView.builder(
                itemCount: locations.length,
                itemBuilder: (context, index) {
                  final location = locations[index];
                  final data = location.data() as Map<String, dynamic>;
                  data['id'] = location.id;

                  final isSelected = _selectedLocation != null && 
                                    _selectedLocation!['lieuId'] == location.id;

                  return Container(
                    margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    decoration: BoxDecoration(
                      color: isSelected 
                          ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected 
                            ? Theme.of(context).colorScheme.primary 
                            : Colors.grey.shade300,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundImage: data['photoCouverture'] != null && 
                                         data['photoCouverture'].isNotEmpty
                            ? NetworkImage(data['photoCouverture'])
                            : null,
                        child: data['photoCouverture'] == null || 
                               data['photoCouverture'].isEmpty
                            ? Icon(Icons.place)
                            : null,
                      ),
                      title: Text(
                        data['nom'] ?? 'Sans nom',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        data['adresse'] ?? data['ville'] ?? 'Adresse inconnue',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: Theme.of(context).colorScheme.primary,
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
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary,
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
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _selectedLocation!['lieuNom'],
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _selectedLocation!['adresse'] ?? '',
                        style: TextStyle(fontSize: 12),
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

  Widget _buildCustomLocationPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Définir un nouvel emplacement',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        SizedBox(height: 12),
        
        TextFormField(
          controller: _adresseController,
          decoration: InputDecoration(
            labelText: 'Adresse',
            prefixIcon: Icon(Icons.location_on),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          readOnly: true,
        ),
        SizedBox(height: 12),
        
        TextFormField(
          controller: _villeController,
          decoration: InputDecoration(
            labelText: 'Ville',
            prefixIcon: Icon(Icons.location_city),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          readOnly: true,
        ),
        SizedBox(height: 20),
        
        Container(
          height: 200,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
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
                      },
                    );
                  },
                  icon: Icon(Icons.map, size: 48, color: Colors.grey[600]),
                ),
                SizedBox(height: 8),
                Text(
                  'Carte interactive',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: Icon(Icons.my_location),
                  label: Text('Utiliser ma position'),
                  onPressed: () {
                    // This would typically use geolocator to get current position
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    side: BorderSide(color: Theme.of(context).colorScheme.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
        
        if (_customLocation != null)
          Container(
            margin: EdgeInsets.only(top: 16),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary,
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
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _customLocation!['adresse'] ?? '',
                        style: TextStyle(fontSize: 13),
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
}
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class MaFichePage extends StatefulWidget {
  const MaFichePage({super.key});

  @override
  State<MaFichePage> createState() => _MaFichePageState();
}

class _MaFichePageState extends State<MaFichePage> {
  final _formKey = GlobalKey<FormState>();
  
  // Contrôleurs pour les champs du formulaire
  final _nomController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _adresseController = TextEditingController();
  final _prixController = TextEditingController();
  
  // Variables pour stocker les valeurs
  String _typeEtablissementPrincipal = 'Restaurant';
  Set<String> _activitesSecondaires = {};
  File? _imageFile;
  List<String> _photos = [];
  
  // Options pour le type d'établissement principal
  final List<String> _typesEtablissementPrincipaux = [
    'Restaurant',
    'Café',
    'Hôtel',
    'Boutique',
    'Service',
    'Autre'
  ];
  
  // Options pour les activités secondaires
  final List<Map<String, dynamic>> _activitesDisponibles = [
    {'nom': 'Restaurant', 'icone': Icons.restaurant},
    {'nom': 'Bar', 'icone': Icons.local_bar},
    {'nom': 'Café', 'icone': Icons.coffee},
    {'nom': 'Piscine', 'icone': Icons.pool},
    {'nom': 'Salle de sport', 'icone': Icons.fitness_center},
    {'nom': 'Spa', 'icone': Icons.spa},
    {'nom': 'Salle de conférence', 'icone': Icons.meeting_room},
    {'nom': 'Wifi', 'icone': Icons.wifi},
    {'nom': 'Parking', 'icone': Icons.local_parking},
    {'nom': 'Climatisation', 'icone': Icons.ac_unit},
    {'nom': 'Service de chambre', 'icone': Icons.room_service},
    {'nom': 'Navette aéroport', 'icone': Icons.airport_shuttle},
  ];
  
  // Horaires
  final Map<String, TimeOfDay> _heureOuverture = {
    'Lundi': const TimeOfDay(hour: 8, minute: 0),
    'Mardi': const TimeOfDay(hour: 8, minute: 0),
    'Mercredi': const TimeOfDay(hour: 8, minute: 0),
    'Jeudi': const TimeOfDay(hour: 8, minute: 0),
    'Vendredi': const TimeOfDay(hour: 8, minute: 0),
    'Samedi': const TimeOfDay(hour: 9, minute: 0),
    'Dimanche': const TimeOfDay(hour: 9, minute: 0),
  };
  
  final Map<String, TimeOfDay> _heureFermeture = {
    'Lundi': const TimeOfDay(hour: 18, minute: 0),
    'Mardi': const TimeOfDay(hour: 18, minute: 0),
    'Mercredi': const TimeOfDay(hour: 18, minute: 0),
    'Jeudi': const TimeOfDay(hour: 18, minute: 0),
    'Vendredi': const TimeOfDay(hour: 18, minute: 0),
    'Samedi': const TimeOfDay(hour: 16, minute: 0),
    'Dimanche': const TimeOfDay(hour: 14, minute: 0),
  };
  
  final Map<String, bool> _jourOuvert = {
    'Lundi': true,
    'Mardi': true,
    'Mercredi': true,
    'Jeudi': true,
    'Vendredi': true,
    'Samedi': true,
    'Dimanche': false,
  };

  @override
  void initState() {
    super.initState();
    // Initialiser les contrôleurs avec des données fictives
    _nomController.text = "Mon Établissement";
    _descriptionController.text = "Description de l'établissement...";
    _adresseController.text = "123 Rue de la République, Abomey-Calavi";
    _prixController.text = "FCFA";
    
    // Initialiser avec quelques activités secondaires si c'est un hôtel
    if (_typeEtablissementPrincipal == 'Hôtel') {
      _activitesSecondaires = {'Restaurant', 'Wifi'};
    }
  }
  
  @override
  void dispose() {
    // Nettoyer les contrôleurs
    _nomController.dispose();
    _descriptionController.dispose();
    _adresseController.dispose();
    _prixController.dispose();
    super.dispose();
  }

  // Méthode pour sélectionner l'image de couverture
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }
  
  // Méthode pour ajouter une photo
  Future<void> _ajouterPhoto() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      setState(() {
        _photos.add(pickedFile.path);
      });
    }
  }
  
  // Méthode pour sélectionner l'heure
  Future<void> _selectTime(BuildContext context, String jour, bool isOpening) async {
    final initialTime = isOpening ? _heureOuverture[jour]! : _heureFermeture[jour]!;
    
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    
    if (pickedTime != null) {
      setState(() {
        if (isOpening) {
          _heureOuverture[jour] = pickedTime;
        } else {
          _heureFermeture[jour] = pickedTime;
        }
      });
    }
  }
  
  // Pour formater l'affichage de l'heure
  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
  
  // Méthode pour afficher la boîte de dialogue de sélection des activités
  void _afficherSelectionActivites() {
    showDialog(
      context: context,
      builder: (context) {
        // Copie temporaire pour modifications dans le dialogue
        Set<String> tempActivites = Set.from(_activitesSecondaires);
        
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Sélectionner les activités disponibles'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _activitesDisponibles.map((activite) {
                    return CheckboxListTile(
                      title: Row(
                        children: [
                          Icon(activite['icone']),
                          const SizedBox(width: 10),
                          Text(activite['nom']),
                        ],
                      ),
                      value: tempActivites.contains(activite['nom']),
                      onChanged: (bool? value) {
                        setStateDialog(() {
                          if (value == true) {
                            tempActivites.add(activite['nom']);
                          } else {
                            tempActivites.remove(activite['nom']);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _activitesSecondaires = tempActivites;
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('Confirmer'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier mon établissement'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image de couverture
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(8),
                      image: _imageFile != null
                          ? DecorationImage(
                              image: FileImage(_imageFile!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: _imageFile == null
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate, size: 50),
                                SizedBox(height: 10),
                                Text('Ajouter une image de couverture'),
                              ],
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Nom de l'établissement
              TextFormField(
                controller: _nomController,
                decoration: const InputDecoration(
                  labelText: 'Nom de l\'établissement',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer un nom';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Type d'établissement principal
              DropdownButtonFormField<String>(
                value: _typeEtablissementPrincipal,
                decoration: const InputDecoration(
                  labelText: 'Catégorie principale d\'établissement',
                  border: OutlineInputBorder(),
                ),
                items: _typesEtablissementPrincipaux.map((String type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _typeEtablissementPrincipal = newValue;
                      
                      // Si on change pour un hôtel, on propose automatiquement certains services
                      if (newValue == 'Hôtel' && _activitesSecondaires.isEmpty) {
                        _activitesSecondaires = {'Wifi', 'Parking'};
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              
              // Activités/Services supplémentaires
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Activités et services disponibles',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // Affichage des activités sélectionnées
                  if (_activitesSecondaires.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _activitesSecondaires.map((activite) {
                        // Trouver l'icône correspondante
                        IconData icone = Icons.check;
                        for (var item in _activitesDisponibles) {
                          if (item['nom'] == activite) {
                            icone = item['icone'];
                            break;
                          }
                        }
                        
                        return Chip(
                          avatar: Icon(icone, size: 18),
                          label: Text(activite),
                          deleteIcon: const Icon(Icons.close, size: 18),
                          onDeleted: () {
                            setState(() {
                              _activitesSecondaires.remove(activite);
                            });
                          },
                        );
                      }).toList(),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Aucune activité ou service sélectionné',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ),
                  
                  const SizedBox(height: 8),
                  
                  // Bouton pour ajouter des activités
                  OutlinedButton.icon(
                    onPressed: _afficherSelectionActivites,
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter des activités/services'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              
              // Adresse
              TextFormField(
                controller: _adresseController,
                decoration: const InputDecoration(
                  labelText: 'Adresse',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer une adresse';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Prix
              TextFormField(
                controller: _prixController,
                decoration: const InputDecoration(
                  labelText: 'Gamme de prix (FCFA)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              
              // Horaires
              const Text(
                'Horaires d\'ouverture',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              
              // Liste des horaires par jour
              ...['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'].map((jour) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(jour),
                      ),
                      Switch(
                        value: _jourOuvert[jour] ?? false,
                        onChanged: (value) {
                          setState(() {
                            _jourOuvert[jour] = value;
                          });
                        },
                      ),
                      if (_jourOuvert[jour] == true) ...[
                        Expanded(
                          flex: 3,
                          child: TextButton(
                            onPressed: () => _selectTime(context, jour, true),
                            child: Text(_formatTime(_heureOuverture[jour]!)),
                          ),
                        ),
                        const Text('à'),
                        Expanded(
                          flex: 3,
                          child: TextButton(
                            onPressed: () => _selectTime(context, jour, false),
                            child: Text(_formatTime(_heureFermeture[jour]!)),
                          ),
                        ),
                      ] else
                        const Expanded(
                          flex: 7,
                          child: Text('  Fermé', style: TextStyle(fontStyle: FontStyle.italic)),
                        ),
                    ],
                  ),
                );
              }).toList(),
              
              const SizedBox(height: 20),
              
              // Photos supplémentaires
              const Text(
                'Photos supplémentaires',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              
              // Affichage des photos
              if (_photos.isNotEmpty)
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _photos.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Stack(
                          children: [
                            Image.file(
                              File(_photos[index]),
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              right: 0,
                              top: 0,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _photos.removeAt(index);
                                  });
                                },
                                child: Container(
                                  color: Colors.red,
                                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              
              const SizedBox(height: 10),
              
              // Bouton pour ajouter des photos
              ElevatedButton.icon(
                onPressed: _ajouterPhoto,
                icon: const Icon(Icons.add_a_photo),
                label: const Text('Ajouter une photo'),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.blue,
                ),
              ),
              
              const SizedBox(height: 30),
              
              // Bouton de mise à jour
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      // Traitement de la soumission du formulaire
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Mise à jour en cours...'),
                          duration: const Duration(seconds: 2),
                          action: SnackBarAction(
                            label: 'OK',
                            onPressed: () {},
                          ),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Mettre à jour',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
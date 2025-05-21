import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/pages/add_lieu/location_details.dart';
import 'package:djaye_plus/repartition_geographique/vue_carte.dart';
import 'package:flutter/material.dart';

class LocationExplorer extends StatefulWidget {
  const LocationExplorer({super.key});

  @override
  _LocationExplorerState createState() => _LocationExplorerState();
}

class _LocationExplorerState extends State<LocationExplorer> {
  String? selectedVille;
  String? selectedQuartier;
  ViewMode viewMode = ViewMode.liste;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Explorer les lieux'),
        actions: [
          IconButton(
            icon: Icon(Icons.map),
            onPressed: () => setState(() => viewMode = ViewMode.carte),
          ),
          IconButton(
            icon: Icon(Icons.list),
            onPressed: () => setState(() => viewMode = ViewMode.liste),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildLocationSelector(),
          
          Expanded(
            child: viewMode == ViewMode.carte 
              ? _buildMapView() 
              : _buildListView(),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationSelector() {
    return Card(
      margin: EdgeInsets.all(8),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            _buildVilleSelector(),
            
            if (selectedVille != null) ...[
              SizedBox(height: 10),
              _buildQuartierSelector(),
            ],
            
            if (selectedVille != null || selectedQuartier != null)
              TextButton(
                child: Text('Tout voir'),
                onPressed: () {
                  setState(() {
                    selectedVille = null;
                    selectedQuartier = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVilleSelector() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('lieux').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return LinearProgressIndicator();
        
        final villes = _extractUniqueVilles(snapshot.data!);
        
        return InputDecorator(
          decoration: InputDecoration(
            labelText: 'Ville',
            prefixIcon: Icon(Icons.location_city),
            border: OutlineInputBorder(),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedVille,
              isDense: true,
              isExpanded: true,
              hint: Text('Toutes les villes'),
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text('Toutes les villes'),
                ),
                ...villes.map((ville) => DropdownMenuItem(
                  value: ville,
                  child: Text(ville),
                )),
              ],
              onChanged: (value) {
                setState(() {
                  selectedVille = value;
                  selectedQuartier = null;
                });
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuartierSelector() {
    return StreamBuilder<QuerySnapshot>(
      stream: selectedVille != null
          ? FirebaseFirestore.instance
              .collection('lieux')
              .where('ville', isEqualTo: selectedVille)
              .snapshots()
          : null,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return SizedBox();
        
        final quartiers = _extractUniqueQuartiers(snapshot.data!);
        
        return AnimatedSwitcher(
          duration: Duration(milliseconds: 300),
          child: quartiers.isNotEmpty
              ? InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Quartier',
                    prefixIcon: Icon(Icons.map),
                    border: OutlineInputBorder(),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedQuartier,
                      isDense: true,
                      isExpanded: true,
                      hint: Text('Tous les quartiers'),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text('Tous les quartiers'),
                        ),
                        ...quartiers.map((quartier) => DropdownMenuItem(
                          value: quartier,
                          child: Text(quartier),
                        )),
                      ],
                      onChanged: (value) {
                        setState(() => selectedQuartier = value);
                      },
                    ),
                  ),
                )
              : SizedBox(),
        );
      },
    );
  }

  List<String> _extractUniqueVilles(QuerySnapshot snapshot) {
    Set<String> uniqueVilles = {};
    
    for (var doc in snapshot.docs) {
      try {
        final data = doc.data() as Map<String, dynamic>;
        if (data.containsKey('ville') && data['ville'] is String && data['ville'].isNotEmpty) {
          uniqueVilles.add(data['ville'] as String);
        }
      } catch (e) {
        print('Erreur lors de l\'extraction de la ville: $e');
      }
    }
    
    return uniqueVilles.toList()..sort();
  }

  List<String> _extractUniqueQuartiers(QuerySnapshot snapshot) {
    Set<String> uniqueQuartiers = {};
    
    for (var doc in snapshot.docs) {
      try {
        final data = doc.data() as Map<String, dynamic>;
        
        if (data.containsKey('quartier') && data['quartier'] is String && data['quartier'].isNotEmpty) {
          uniqueQuartiers.add(data['quartier'] as String);
        }
        else if (data.containsKey('adresseComplete') && data['adresseComplete'] is String) {
          final String adresse = data['adresseComplete'] as String;
          final String? quartier = _extraireQuartierDeAdresse(adresse);
          if (quartier != null && quartier.isNotEmpty) {
            uniqueQuartiers.add(quartier);
          }
        }
      } catch (e) {
        print('Erreur lors de l\'extraction du quartier: $e');
      }
    }
    
    return uniqueQuartiers.toList()..sort();
  }

  String? _extraireQuartierDeAdresse(String adresse) {

    
    final List<String> composants = adresse.split(',');
    
    if (composants.length >= 2) {
      String potentielQuartier = composants[1].trim();
      return potentielQuartier;
    }
    
    return null;
  }

 Widget _buildMapView() {
  return Scaffold(
    appBar: AppBar(
      title: Text('Carte des Lieux'),
      actions: [
        IconButton(
          icon: Icon(Icons.filter_list),
          onPressed: () {
          },
        ),
      ],
    ),
    body: Seeallbien(),
  );
}

  Widget _buildListView() {
    return StreamBuilder<QuerySnapshot>(
      stream: _buildQuery(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
        
        final allDocs = snapshot.data!.docs;
        
        List<QueryDocumentSnapshot> lieux = allDocs;
        
        if (selectedVille != null && selectedQuartier != null) {
          lieux = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            
            if (data.containsKey('quartier') && data['quartier'] == selectedQuartier) {
              return true;
            }
            
            if (data.containsKey('adresseComplete') && data['adresseComplete'] is String) {
              final String adresse = data['adresseComplete'] as String;
              final String? quartierExtrait = _extraireQuartierDeAdresse(adresse);
              return quartierExtrait == selectedQuartier;
            }
            
            return false;
          }).toList();
        }
        
        if (lieux.isEmpty) {
          return Center(child: Text('Aucun lieu trouvé'));
        }
        
        return ListView.builder(
          itemCount: lieux.length,
          itemBuilder: (context, index) {
            final lieu = lieux[index].data() as Map<String, dynamic>;
            return LieuCard(lieu: lieu);
          },
        );
      },
    );
  }

  Stream<QuerySnapshot>? _buildQuery() {
    if (selectedVille == null) {
      return FirebaseFirestore.instance.collection('lieux').snapshots();
    } else if (selectedQuartier == null) {
      return FirebaseFirestore.instance
          .collection('lieux')
          .where('ville', isEqualTo: selectedVille)
          .snapshots();
    } else {

      return FirebaseFirestore.instance
          .collection('lieux')
          .where('ville', isEqualTo: selectedVille)
          .snapshots();
    }
  }
}

class LieuCard extends StatelessWidget {
  final Map<String, dynamic> lieu;

  const LieuCard({super.key, required this.lieu});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
 Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => LocationDetailScreen(
        location: {
          ...lieu, 
        },
      ),
    ),
  );        },
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCoverImage(),
              
              SizedBox(height: 12),
              
              Text(
                lieu['nom'] ?? 'Nom inconnu',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              SizedBox(height: 4),
              
              // Localisation
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.grey),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _buildLocationText(),
                      style: TextStyle(color: Colors.grey[600]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 8),
              
              // Tags et infos complémentaires
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _buildTags(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoverImage() {
    return Stack(
      children: [
        Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            image: lieu['photoCouverture'] != null
                ? DecorationImage(
                    image: NetworkImage(lieu['photoCouverture']),
                    fit: BoxFit.cover,
                  )
                : null,
            color: Colors.grey[200],
          ),
          child: lieu['photoCouverture'] == null
              ? Center(child: Icon(Icons.photo, size: 40, color: Colors.grey))
              : null,
        ),
        Positioned(
          bottom: 8,
          left: 8,
          right: 8,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              lieu['nom'] ?? '',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  String _buildLocationText() {
    final ville = lieu['ville'] ?? '';
    final quartier = lieu['quartier'] ?? '';
    final adresse = lieu['adresseComplete'] ?? lieu['adresse'] ?? '';
    
    if (quartier.isNotEmpty && ville.isNotEmpty) {
      return '$quartier, $ville';
    } else if (ville.isNotEmpty) {
      return ville;
    } else if (adresse.isNotEmpty) {
      return adresse.split(',').take(2).join(',');
    }
    return 'Localisation inconnue';
  }

  List<Widget> _buildTags() {
    final tags = <Widget>[];
    
    // Prix
    if (lieu['prixEntree'] != null) {
      tags.add(Chip(
        label: Text('${lieu['prixEntree']} FCFA'),
        visualDensity: VisualDensity.compact,
        backgroundColor: Colors.blue[50],
      ));
    }
    
    // Catégorie
    if (lieu['categorieNom'] != null) {
      tags.add(Chip(
        label: Text(lieu['categorieNom']),
        visualDensity: VisualDensity.compact,
        backgroundColor: Colors.green[50],
      ));
    }
    
    final otherTags = lieu['tags'];
    if (otherTags != null && otherTags is List) {
      tags.addAll(otherTags.take(3).map((tag) => Chip(
        label: Text(tag.toString()),
        visualDensity: VisualDensity.compact,
        backgroundColor: Colors.orange[50],
      )));
    }
    
    return tags;
  }
}

enum ViewMode { carte, liste, ville }
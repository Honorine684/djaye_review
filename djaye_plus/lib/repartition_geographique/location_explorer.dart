import 'dart:ui';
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
  bool showStats = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Explorer les lieux',style: TextStyle(color: Colors.white),),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.analytics_outlined,color: Colors.white,),
            onPressed: () => setState(() => showStats = !showStats),
            tooltip: 'Statistiques',
          ),
          IconButton(
            icon: Icon(viewMode == ViewMode.carte ? Icons.list : Icons.map,color: Colors.white,),
            onPressed: () => setState(() => 
              viewMode = viewMode == ViewMode.carte ? ViewMode.liste : ViewMode.carte
            ),
            tooltip: viewMode == ViewMode.carte ? 'Vue liste' : 'Vue carte',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.deepPurple.shade50, Colors.white],
          ),
        ),
        child: Column(
          children: [
            _buildLocationSelector(),
            
            if (showStats) _buildStatsSection(),
            
            Expanded(
              child:_buildListView()
              /* viewMode == ViewMode.carte 
                ? _buildMapView() 
                : _buildListView(),*/
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationSelector() {
    return Container(
      margin: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.filter_list, color: Colors.deepPurple),
                ),
                SizedBox(width: 12),
                Text(
                  'Filtrer par localisation',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 20),
            
            _buildVilleSelector(),
            
            if (selectedVille != null) ...[
              SizedBox(height: 16),
              _buildQuartierSelector(),
            ],
            
            if (selectedVille != null || selectedQuartier != null) ...[
              SizedBox(height: 16),
              Center(
                child: TextButton.icon(
                  icon: Icon(Icons.clear_all),
                  label: Text('Réinitialiser'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.deepPurple,
                    backgroundColor: Colors.deepPurple.shade50,
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      selectedVille = null;
                      selectedQuartier = null;
                    });
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.analytics, color: Colors.orange),
                ),
                SizedBox(width: 12),
                Text(
                  'Répartition par ville',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            _buildVilleStats(),
          ],
        ),
      ),
    );
  }

  Widget _buildVilleStats() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('lieux').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            height: 100,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        
        final villeStats = _calculateVilleStats(snapshot.data!);
        
        return Container(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: villeStats.length,
            itemBuilder: (context, index) {
              final entry = villeStats.entries.elementAt(index);
              final isSelected = selectedVille == entry.key;
              
              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedVille = isSelected ? null : entry.key;
                    selectedQuartier = null;
                  });
                },
                child: Container(
                  width: 140,
                  margin: EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isSelected 
                        ? [Colors.deepPurple, Colors.deepPurple.shade700]
                        : [Colors.grey.shade100, Colors.grey.shade200],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? Colors.deepPurple : Colors.grey.shade300,
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.location_city,
                              color: isSelected ? Colors.white : Colors.grey[600],
                              size: 20,
                            ),
                            Spacer(),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.white.withOpacity(0.2) : Colors.deepPurple.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${entry.value}',
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.deepPurple,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          entry.key,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey[800],
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4),
                        Text(
                          '${entry.value} lieu${entry.value > 1 ? 's' : ''}',
                          style: TextStyle(
                            color: isSelected ? Colors.white70 : Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Map<String, int> _calculateVilleStats(QuerySnapshot snapshot) {
    Map<String, int> stats = {};
    
    for (var doc in snapshot.docs) {
      try {
        final data = doc.data() as Map<String, dynamic>;
        if (data.containsKey('ville') && data['ville'] is String && data['ville'].isNotEmpty) {
          final ville = data['ville'] as String;
          stats[ville] = (stats[ville] ?? 0) + 1;
        }
      } catch (e) {
        print('Erreur lors du calcul des statistiques: $e');
      }
    }
    
    // Trier par nombre de lieux (décroissant)
    var sortedEntries = stats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return Map.fromEntries(sortedEntries);
  }

  Widget _buildVilleSelector() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('lieux').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            height: 56,
            child: Center(child: LinearProgressIndicator()),
          );
        }
        
        final villes = _extractUniqueVilles(snapshot.data!);
        final villeStats = _calculateVilleStats(snapshot.data!);
        
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Ville',
              labelStyle: TextStyle(color: Colors.deepPurple),
              prefixIcon: Icon(Icons.location_city, color: Colors.deepPurple),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                    child: Row(
                      children: [
                        Expanded(child: Text(ville)),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${villeStats[ville] ?? 0}',
                            style: TextStyle(
                              color: Colors.deepPurple,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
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
              ? Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Quartier',
                      labelStyle: TextStyle(color: Colors.deepPurple),
                      prefixIcon: Icon(Icons.map, color: Colors.deepPurple),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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

 /* Widget _buildMapView() {
    return Container(
      margin: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Scaffold(
          appBar: AppBar(
            title: Text('Carte des Lieux'),
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: Icon(Icons.filter_list),
                onPressed: () {},
              ),
            ],
          ),
          body: Seeallbien(),
        ),
      ),
    );
  }*/

  Widget _buildListView() {
    return StreamBuilder<QuerySnapshot>(
      stream: _buildQuery(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.deepPurple),
                SizedBox(height: 16),
                Text('Chargement des lieux...'),
              ],
            ),
          );
        }
        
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
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.location_off, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Aucun lieu trouvé',
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
                if (selectedVille != null || selectedQuartier != null) ...[
                  SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        selectedVille = null;
                        selectedQuartier = null;
                      });
                    },
                    child: Text('Voir tous les lieux'),
                  ),
                ],
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: EdgeInsets.all(16),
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
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => LocationDetailScreen(
                location: {...lieu},
              ),
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCoverImage(),
              
              SizedBox(height: 16),
              
              Text(
                lieu['nom'] ?? 'Nom inconnu',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              
              SizedBox(height: 8),
              
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(Icons.location_on, size: 16, color: Colors.deepPurple),
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _buildLocationText(),
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 12),
              
              Wrap(
                spacing: 8,
                runSpacing: 8,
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
          height: 160,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            image: lieu['photoCouverture'] != null
                ? DecorationImage(
                    image: NetworkImage(lieu['photoCouverture']),
                    fit: BoxFit.cover,
                  )
                : null,
            gradient: lieu['photoCouverture'] == null
                ? LinearGradient(
                    colors: [Colors.grey.shade200, Colors.grey.shade300],
                  )
                : null,
          ),
          child: lieu['photoCouverture'] == null
              ? Center(
                  child: Icon(Icons.photo_camera, size: 48, color: Colors.grey[400]),
                )
              : null,
        ),
        Positioned(
          bottom: 12,
          left: 12,
          right: 12,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  lieu['nom'] ?? '',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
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
    
    if (lieu['prixEntree'] != null) {
      tags.add(Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue.shade400, Colors.blue.shade600],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '${lieu['prixEntree']} FCFA',
          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ));
    }
    
    if (lieu['categorieNom'] != null) {
      tags.add(Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green.shade400, Colors.green.shade600],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          lieu['categorieNom'],
          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ));
    }
    
    final otherTags = lieu['tags'];
    if (otherTags != null && otherTags is List) {
      tags.addAll(otherTags.take(2).map((tag) => Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.orange.shade400, Colors.orange.shade600],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          tag.toString(),
          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      )));
    }
    
    return tags;
  }
}

enum ViewMode { carte, liste, ville }
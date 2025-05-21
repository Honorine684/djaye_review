import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/pages/add_lieu/location_details.dart';
import 'package:djaye_plus/repartition_geographique/vue_carte_maps.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class Seeallbien extends StatefulWidget {
  const Seeallbien({super.key});

  @override
  State<Seeallbien> createState() => SeeallbienState();
}

class SeeallbienState extends State<Seeallbien> {
  List<Lieu> allLieux = [];
  List<Lieu> filteredLieux = [];
  TextEditingController searchController = TextEditingController();
  StreamSubscription? _lieuxSubscription;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    searchController.addListener(onSearchChanged);
    _loadLieux();
  }

  Future<void> _loadLieux() async {
    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('lieux')
          .where('visibilite', isEqualTo: true)
          .get();

      List<Lieu> loadedLieux = querySnapshot.docs.map((doc) {
        return Lieu(
            id: doc.id,
            nom: doc['nom'],
            description: doc['description'],
            categorieId: doc['categorieId'],
            categorieNom: doc['categorieNom'],
            adresse: doc['adresse'],
            ville: doc['ville'],
            position: doc['position'],
            prixEntree: doc['prixEntree'],
            equipements: doc['equipements'],
            heureOuverture: doc['heureOuverture'],
            photoCouverture: doc['photoCouverture']
            );
      }).toList();

      setState(() {
        allLieux = loadedLieux;
        filteredLieux = List.from(allLieux);
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de chargement: ${e.toString()}')),
      );
    }
  }

  @override
  void dispose() {
    searchController.removeListener(onSearchChanged);
    searchController.dispose();
    _lieuxSubscription?.cancel();
    super.dispose();
  }

  void onSearchChanged() {
    filterLieux();
  }

  void filterLieux() {
    final query = searchController.text.toLowerCase();

    setState(() {
      filteredLieux = allLieux.where((lieu) {
        return lieu.nom.toLowerCase().contains(query) ||
            lieu.adresse.toLowerCase().contains(query) ||
            (lieu.categorieNom.toLowerCase()).contains(query) ||
            lieu.ville.toLowerCase().contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: searchController,
          decoration: InputDecoration(
            hintText: 'Rechercher par catégorie, nom, ville...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        searchController.clear();
                        filterLieux();
                      });
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(30.0),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.grey[200],
            contentPadding:
                const EdgeInsets.symmetric(vertical: 10.0, horizontal: 20.0),
          ),
          onChanged: (value) {
            filterLieux();
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                color: Color(0xfff5f5f5),
              ),
              child: IconButton(
                onPressed: () {
                  if (searchController.text.isEmpty) {
                    filteredLieux = List.from(allLieux);
                  }
                  showRoundedBottomSheet();
                },
                icon: const Icon(Icons.filter_list),
              ),
            ),
          ),
        ],
      ),
      body: const SingleChildScrollView(
        child: Column(
          children: [SeeallbienwidgetMap()],
        ),
      ),
    );
  }

  void showRoundedBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.60,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
          ),
          child: Column(
            children: [
              SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "${filteredLieux.length} résultats trouvés",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w300),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  itemCount: filteredLieux.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => LocationDetailScreen(
                              location: filteredLieux[index].toMap(),
                            ),
                          ),
                        );
                      },
                      child: Container(
                        width: MediaQuery.of(context).size.width * 0.88,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.2),
                              spreadRadius: 2,
                              blurRadius: 5,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: filteredLieux[index]
                                      .photoCouverture
                                      .isNotEmpty
                                  ? Image.memory(
                                      base64Decode(
                                          filteredLieux[index].photoCouverture),
                                      width: MediaQuery.of(context).size.width *
                                          0.3,
                                      height: 150,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      width: MediaQuery.of(context).size.width *
                                          0.3,
                                      height: 150,
                                      color: Colors.grey[300],
                                      child: Icon(Icons.image_not_supported,
                                          size: 50, color: Colors.grey),
                                    ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      filteredLieux[index].nom,
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      "${filteredLieux[index].categorieNom} - ${filteredLieux[index].ville}",
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[600]),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      filteredLieux[index].adresse,
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[600]),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.phone,
                                            color: Colors.grey, size: 16),
                                        SizedBox(width: 4),
                                        
                                        Icon(Icons.schedule,
                                            color: Colors.grey, size: 16),
                                        SizedBox(width: 4),
                                        Text(
                                          filteredLieux[index].heureOuverture,
                                          style: TextStyle(
                                              fontSize: 12, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      "${filteredLieux[index].prixEntree} FCFA",
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

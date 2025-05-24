import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
final FirebaseFirestore _firestore = FirebaseFirestore.instance;

class PlaceService {
  
  final CollectionReference categorie = FirebaseFirestore.instance.collection("categories");
  final CollectionReference lieu = FirebaseFirestore.instance.collection("lieux");

    Stream<QuerySnapshot> getCategoriePlace(){
    final categoriePlace = categorie.
    where('type',isEqualTo: 'place').
    snapshots();
    return categoriePlace;
  }

Future<DocumentReference<Object?>> addlieu(
  String partenaireId,
  String partenaireNom,
  String nom,
  String description,
  String categorieId,
  String categorieNom,
  String adresse,
  String ville,
  double latitude,
  double longitude,
  double prixEntree,
  String numeroTelephone,
  List<String> equipements,
  List<String> images,
  List<String> videos,
  List<String> tags,
  String photoCouverture,
  String heureOuverture, {
  String etat = "partenaire",
  String disponibiliteMenu = "non disponible",
  int views = 0,
  bool visibilite = true,
  List<String> followers = const [],
}) async {
  try {
     final addressDetails = await _getDetailedAddress(latitude, longitude);
    DocumentReference lieuRef = await lieu.add({
      'partenaireId': partenaireId,
      'partenaireNom': partenaireNom,
      'nom': nom,
      'description': description,
      'categorieId': categorieId,
      'categorieNom': categorieNom,
      'adresse': adresse,
      'adresseComplete': addressDetails['fullAddress'],
      'ville': addressDetails['city'],
      'quartier': addressDetails['neighbourhood'] ?? addressDetails['suburb'] ?? '',
      'arrondissement': addressDetails['borough'] ?? '',
      'codePostal': addressDetails['postcode'] ?? '',
      'position': GeoPoint(latitude, longitude),
      'addressComponents': {
      'road': addressDetails['road'],
      'quarter': addressDetails['quarter'],
      'cityDistrict': addressDetails['cityDistrict'],},
      'prixEntree': prixEntree,
      'numeroTelephone':numeroTelephone,
      'equipements': equipements, 
      'images': images,
      'videos':videos,
      'tags': tags,
      'photoCouverture': photoCouverture,
      'heureOuverture': heureOuverture,
      'etat': etat,
      'disponibiliteMenu': disponibiliteMenu,
      'views': views,
      'visibilite': visibilite,
      'followers': followers,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(), 
    });

    return lieuRef;
  } catch (e) {
    print("Erreur lors de l'ajout du lieu $e");
    rethrow;
  }
}


Future<void> deleteLocation(String id)async{
  return lieu.doc(id).delete();
}

Future<void> updateLieu(String id, Map<String, dynamic> data) async {
    await FirebaseFirestore.instance
        .collection('lieux')
        .doc(id)
        .update(data);
  }
  Future<Map<String, dynamic>?> getLieuById(String id) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('lieux').doc(id).get();
      if (doc.exists) {
        return {...doc.data()!, 'id': doc.id};
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
   Future<Map<String, dynamic>> _getDetailedAddress(double lat, double lng) async {
  final response = await http.get(
    Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=18&addressdetails=1'),
    headers: {'User-Agent': 'djaye_pro'},
  );

  if (response.statusCode == 200) {
    final data = json.decode(response.body);
    final address = data['address'];
    
    return {
      'fullAddress': data['display_name'],
      'city': address['city'] ?? address['town'] ?? address['village'] ?? '',
      'neighbourhood': address['neighbourhood'],
      'suburb': address['suburb'],
      'borough': address['borough'],
      'postcode': address['postcode'],
      'road': address['road'],
      'quarter': address['quarter'],
      'cityDistrict': address['cityDistrict'],
    };
  }
  throw Exception('Failed to fetch address details');
}
 Future<double> getAverageRatingForPartner(String partnerId) async {
    try {

      final placesSnapshot = await _firestore
          .collection('lieux')
          .where('partenaireId', isEqualTo: partnerId)
          .get();

      // Récupérer tous les événements du partenaire
      final eventsSnapshot = await _firestore
          .collection('evenements')
          .where('partenaireId', isEqualTo: partnerId)
          .get();

      double totalRating = 0;
      int totalItems = 0;

      // Calculer la moyenne pour les lieux
      for (var doc in placesSnapshot.docs) {
        final data = doc.data();
        if (data['averageRating'] != null) {
          totalRating += data['averageRating'];
          totalItems++;
        }
      }

      // Calculer la moyenne pour les événements
      for (var doc in eventsSnapshot.docs) {
        final data = doc.data();
        if (data['averageRating'] != null) {
          totalRating += data['averageRating'];
          totalItems++;
        }
      }

      return totalItems > 0 ? totalRating / totalItems : 0.0;
    } catch (e) {
      print('Erreur lors du calcul de la moyenne: $e');
      return 0.0;
    }
  }
}



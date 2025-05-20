import 'package:cloud_firestore/cloud_firestore.dart';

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
  String adminId,
  String adminNom,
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
  String etat = "sans partenaire",
  String partenaireId = '',
  String partenaireNom = '',
  String disponibiliteMenu = "non disponible",
  int views = 0,
  bool visibilite = true,
  List<String> followers = const [],
}) async {
  try {
    final lieuRef = await FirebaseFirestore.instance.collection('lieux').add({
      'adminId': adminId,
      'adminNom': adminNom,
      'nom': nom,
      'description': description,
      'categorieId': categorieId,
      'categorieNom': categorieNom,
      'adresse': adresse,
      'ville': ville,
      'position': GeoPoint(latitude, longitude),
      'prixEntree': prixEntree,
      'numeroTelephone':numeroTelephone,
      'equipements': equipements, 
      'images': images,
      'videos':videos,
      'tags': tags,
      'photoCouverture': photoCouverture,
      
      'heureOuverture': heureOuverture,
      'etat': etat,
      'partenaireId': partenaireId,
      'partenaireNom': partenaireNom,
      'disponibiliteMenu': disponibiliteMenu,
      'views': views,
      'visibilite': visibilite,
      'followers': followers,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(), 
    });

    return lieuRef;
  } catch (e) {
    print("Erreur lors de l'ajout du lieu: $e");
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
}


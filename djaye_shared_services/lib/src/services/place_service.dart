import 'package:cloud_firestore/cloud_firestore.dart';
<<<<<<< HEAD
import 'package:djaye_shared_services/src/utils/tags_data_complete.dart';

class PlaceService {
  final CollectionReference categorie =
      FirebaseFirestore.instance.collection("categories");
  final CollectionReference lieu =
      FirebaseFirestore.instance.collection("lieux");

  Stream<QuerySnapshot> getCategoriePlace() {
    final categoriePlace =
        categorie.where('type', isEqualTo: 'place').snapshots();
    return categoriePlace;
  }

  Stream<QuerySnapshot> getfewCategoriePlace(){
    final categoriePlace = categorie.
    where('type',isEqualTo: 'place').
    limit(8).
=======

class PlaceService {
  
  final CollectionReference categorie = FirebaseFirestore.instance.collection("categories");
  final CollectionReference lieu = FirebaseFirestore.instance.collection("lieux");

    Stream<QuerySnapshot> getCategoriePlace(){
    final categoriePlace = categorie.
    where('type',isEqualTo: 'place').
>>>>>>> origin/partner-file
    snapshots();
    return categoriePlace;
  }

<<<<<<< HEAD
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
    double prixMinimum,
    double prixMaximum,
    List<String> equipements,
    List<String> images,
    List<String> tags,
    String photoCouverture,
    String heureOuverture, {
    String etat = "sans partenaire",
    String partenaireId = '',
    String partenaireNom = '',
    int views = 0,
    bool visibilite = true,
  }) async {
    try {
      DocumentReference lieuRef = await lieu.add({
        'adminId': adminId,
        'adminNom': adminNom,
        'nom': nom,
        'description': description,
        'categorieId': categorieId,
        'categorieNom': categorieNom,
        'adresse': adresse,
        'ville': ville,
        'latitude': latitude,
        'longitude': longitude,
        'etat': etat,
        'prixEntree': prixEntree,
        'prixMinimum': prixMinimum,
        'prixMaximum': prixMaximum,
        'equipements': FieldValue.arrayUnion(equipements),
        'images': FieldValue.arrayUnion(images),
        'tags': FieldValue.arrayUnion(tags),
        'photoCouverture': photoCouverture,
        'heureOuverture': heureOuverture,
        'partenaireId': partenaireId,
        'partenaireNom': partenaireNom,
        'visibilite': visibilite,
        'views': views,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return lieuRef;
    } catch (e) {
      print("Erreur lors de l'ajout du lieu $e");
      rethrow;
    }
  }

  Future<void> deleteLocation(String id) async {
    return lieu.doc(id).delete();
  }

  Future<void> updateLieu(String id, Map<String, dynamic> data) async {
    await FirebaseFirestore.instance.collection('lieux').doc(id).update(data);
  }

  Future<Map<String, dynamic>?> getLieuById(String id) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('lieux').doc(id).get();
=======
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
  double prixMinimum,
  double prixMaximum,
  List<String> equipements,
  List<String> images,
  List<String> tags,
  String photoCouverture,
  String heureOuverture, {
  String etat = "partenaire",
  bool visibilite = false,
  String disponibiliteMenu = "non disponible",
  List<String> following = const [],
}) async {
  try {
    DocumentReference lieuRef = await lieu.add({
      'partenaireId': partenaireId,
      'partenaireNom': partenaireNom,
      'nom': nom,
      'description': description,
      'categorieId': categorieId,
      'categorieNom': categorieNom,
      'adresse': adresse,
      'ville': ville,
      'latitude': latitude,
      'longitude': longitude,
      'etat': etat,
      'prixEntree': prixEntree,
      'prixMinimum': prixMinimum,
      'prixMaximum': prixMaximum,
      'equipements': FieldValue.arrayUnion(equipements),
      'images': FieldValue.arrayUnion(images),
      'tags': FieldValue.arrayUnion(tags),
      'photoCouverture': photoCouverture,
      'heureOuverture': heureOuverture,
      'visibilite': visibilite,
      'disponibiliteMenu': disponibiliteMenu,
      'following': following,
      'createdAt': FieldValue.serverTimestamp(),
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
>>>>>>> origin/partner-file
      if (doc.exists) {
        return {...doc.data()!, 'id': doc.id};
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
<<<<<<< HEAD

  Future<List<DocumentSnapshot>> getLieuxByTags(List<String> tags,
      {int limit = 10}) async {
    try {
      // Requête pour trouver des lieux contenant au moins un des tags
      QuerySnapshot snapshot =
          await lieu.where('tags', arrayContainsAny: tags).limit(limit).get();

      return snapshot.docs;
    } catch (e) {
      print("Erreur lors de la recherche par tags $e");
      rethrow;
    }
  }

// Méthode pour recommander des lieux en fonction de l'humeur
  Future<List<DocumentSnapshot>> getLieuxByMood(String mood,
      {int limit = 10}) async {
    try {
      // Récupérer les tags associés à cette humeur
      List<String> moodTags = TagsData.getTagsForMood(mood);

      if (moodTags.isEmpty) {
        return [];
      }

      // Utiliser ces tags pour trouver des lieux correspondants
      return await getLieuxByTags(moodTags, limit: limit);
    } catch (e) {
      print("Erreur lors de la recommandation par humeur $e");
      rethrow;
    }
  }
}
=======
}

>>>>>>> origin/partner-file

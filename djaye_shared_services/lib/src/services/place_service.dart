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

  Stream<QuerySnapshot> getfewCategoriePlace(){
    final categoriePlace = categorie.
    where('type',isEqualTo: 'place').
    limit(8).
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
    double prixMinimum,
    double prixMaximum,
    List <String> equipements,
    List<String> images,
    String photoCouverture,
    String heureOuverture,
    {
    String etat = "partenaire", 
    bool visibilite = false,
    disponibiliteMenu = false,
   
  }) async{ 
   try{
     DocumentReference lieuRef = await lieu.add({
      'partenaireId':partenaireId,
      'partenaireNom':partenaireNom,
      'nom': nom,
      'description': description,
      'categorieId':categorieId,
      'categorieNom':categorieNom,
      'adresse': adresse,
      'ville':ville,
      'latitude':latitude,
      'longitude':longitude,
      'etat': etat,
      'prixEntree':prixEntree,
      'prixMinimum':prixMinimum,
      'prixMaximum':prixMaximum,
      'equipements':FieldValue.arrayUnion(equipements),
      'images': FieldValue.arrayUnion(images),
      'photoCouverture':photoCouverture,
      'heureOuverture':heureOuverture,
      'visibilite':visibilite,
      'disponibiliteMenu':disponibiliteMenu,
      'createdAt': FieldValue.serverTimestamp(), 
      
    });
    return lieuRef;
  
   }catch(e){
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
}


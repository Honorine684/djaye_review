import 'package:cloud_firestore/cloud_firestore.dart';

class Firestoreservice {
  
  final CollectionReference categorie = FirebaseFirestore.instance.collection("categories");
  final CollectionReference lieu = FirebaseFirestore.instance.collection("lieux");

    Stream<QuerySnapshot> getCategoriePlace(){
    final categoriePlace = categorie.
    where('type',isEqualTo: 'place').
    snapshots();
    return categoriePlace;
  }

  Future<DocumentReference<Object?>> addlieu(
   /* String adminId,
    String adminNom,*/
    String nom,
    String description,
    String categorieId,
    String categorieNom,
    String adresse,
    String ville,
    double latitude,
    double longitude,
    double prixEntree,
    List <String> equipements,
    List<String> images,
    String photoCouverture,
    String heureOuverture,
    {
    String etat = "sans partenaire", 
    String partenaireId = '',
    String partenaireNom = '',
   
  }) async{ 
   try{
     DocumentReference lieuRef = await lieu.add({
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
      'equipements':FieldValue.arrayUnion(equipements),
      'images': FieldValue.arrayUnion(images),
      'photoCouverture':photoCouverture,
      'heureOuverture':heureOuverture,
      'partenaireId':partenaireId,
      'partenaireNom':partenaireNom,
      'createdAt': FieldValue.serverTimestamp(), 
    });
    return lieuRef;
  
   }catch(e){
    print("Erreur lors de l'ajout du lieu $e");
    rethrow;
   }
}
}
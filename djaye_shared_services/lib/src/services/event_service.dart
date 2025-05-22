import 'package:cloud_firestore/cloud_firestore.dart';

class EventService {
  final CollectionReference evenement = FirebaseFirestore.instance.collection("evenements");
  final CollectionReference categorie = FirebaseFirestore.instance.collection("categories");
  
  Stream<QuerySnapshot> getCategorieEvent() {
    final categorieEvent = categorie
        .where('type', isEqualTo: 'event')
        .snapshots();
    return categorieEvent;
  }
  
  Stream<QuerySnapshot> getLieux() {
    return FirebaseFirestore.instance.collection("lieux").snapshots();
  }

  Future<DocumentReference<Object?>> addEvent(
    String partenaireId,
    String partenaireNom,
    String nom,
    String description,
    String lieuId,
    String lieuNom,
    String adresse,
    String ville,
    String categorieId,
    String categorieNom,
    DateTime dateDebut,
    DateTime dateFin,
    double prixEntree,
    List<String> equipements,
    List<String> images,
    List<String> videos,
    List<String> tags,
    String photoCouverture,
    GeoPoint position,
    {
      
      String etat = "partenaire",
      bool visibilite = false,
      String disponibiliteTicket = "non disponible",
      int views = 0,
    }
  ) async {
    try {
      DocumentReference eventRef = await evenement.add({
        'partenaireId':partenaireId,
        'partenaireNom':partenaireNom,
        'nom': nom,
        'description': description,
        'lieuId': lieuId,
        'lieuNom': lieuNom,
        'adresse': adresse,
        'ville': ville,
        'categorieId': categorieId,
        'categorieNom': categorieNom,
        'dateDebut': dateDebut,
        'dateFin': dateFin,
        'prixEntree': prixEntree,
        'equipements': equipements,
        'images': images,
        'videos':videos,
        'tags':tags,
        'photoCouverture': photoCouverture,
        'position': position,
        'etat': etat,
        'visibilite':visibilite,
        'views':views,
        'disponibiliteTicket':disponibiliteTicket,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(), 
      });
      return eventRef;
    } catch (e) {
      print("Erreur lors de l'ajout de l'événement: $e");
      rethrow;
    }
  }

  Future<void> deleteEvent(String id) async {
    return evenement.doc(id).delete();
  }

  Future<void> updateEvent(String id, Map<String, dynamic> data) async {
    await FirebaseFirestore.instance
        .collection('evenements')
        .doc(id)
        .update(data);
  }
  
  Future<Map<String, dynamic>?> getEventById(String id) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('evenements').doc(id).get();
      if (doc.exists) {
        return {...doc.data()!, 'id': doc.id};
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }


}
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
    double latitude,
    double longitude,
    String adresse,
    String ville,
    String categorieId,
    String categorieNom,
    DateTime dateDebut,
    DateTime dateFin,
    double prixEntree,
    List<String> equipements,
    List<String> images,
    List<String> tags,
    String photoCouverture,
    {
      String etat = "partenaire",
      bool visibilite = false,
      String disponibiliteTicket = "non disponible",
      int views = 0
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
        'latitude': latitude,
        'longitude': longitude,
        'adresse': adresse,
        'ville': ville,
        'categorieId': categorieId,
        'categorieNom': categorieNom,
        'dateDebut': dateDebut,
        'dateFin': dateFin,
        'prixEntree': prixEntree,
        'equipements': FieldValue.arrayUnion(equipements),
        'tags': FieldValue.arrayUnion(tags),
        'images': FieldValue.arrayUnion(images),
        'photoCouverture': photoCouverture,
        'etat': etat,
        'visibilite':visibilite,
        'disponibiliteTicket':disponibiliteTicket,
        'views':views,
        'createdAt': FieldValue.serverTimestamp(),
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
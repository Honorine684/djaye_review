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
    String adminId,
    String adminNom,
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
      
      String etat = "sans partenaire",
      bool visibilite = true,
      String disponibiliteTicket = "non disponible",
      int views = 0,
      String partenaireId = '',
      String partenaireNom = '',
    }
  ) async {
    try {
      DocumentReference eventRef = await evenement.add({
        'adminId':adminId,
        'adminNom':adminNom,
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

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Future<List<Map<String, dynamic>>> getEventsByUser(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('evenements')
          .where('createdBy', isEqualTo: userId)
          .orderBy('dateDebut', descending: false)
          .get();
      
      return querySnapshot.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des événements par utilisateur: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getUpcomingEvents() async {
    try {
      final querySnapshot = await _firestore
          .collection('evenements')
          .where('dateDebut', isGreaterThan: Timestamp.fromDate(DateTime.now()))
          .orderBy('dateDebut', descending: false)
          .get();
      
      return querySnapshot.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des événements à venir: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getPartnerEvents() async {
    try {
      final querySnapshot = await _firestore
          .collection('evenements')
          .where('etat', isEqualTo: 'partenaire')
          .where('visibilite', isEqualTo: true)
          .orderBy('dateDebut', descending: false)
          .get();
      
      return querySnapshot.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des événements partenaires: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getNonPartnerEvents() async {
    try {
      final querySnapshot = await _firestore
          .collection('evenements')
          .where('etat', isEqualTo: 'admin')
          .orderBy('dateDebut', descending: false)
          .get();
      
      return querySnapshot.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des événements sans partenaire: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> searchEvents(String searchQuery) async {
    try {
      // Recherche basée sur les champs spécifiques
      final querySnapshot = await _firestore
          .collection('evenements')
          .orderBy('dateDebut')
          .get();
      
      // Filtrage manuel car Firestore ne prend pas en charge la recherche textuelle directe
      final filteredDocs = querySnapshot.docs.where((doc) {
        final data = doc.data();
        final searchLower = searchQuery.toLowerCase();
        
        final nom = (data['nom'] ?? '').toLowerCase();
        final description = (data['description'] ?? '').toLowerCase();
        final lieuNom = (data['lieuNom'] ?? '').toLowerCase();
        final ville = (data['ville'] ?? '').toLowerCase();
        
        return nom.contains(searchLower) ||
               description.contains(searchLower) ||
               lieuNom.contains(searchLower) ||
               ville.contains(searchLower);
      }).toList();
      
      return filteredDocs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Erreur lors de la recherche d\'événements: $e');
      rethrow;
    }
  }

}
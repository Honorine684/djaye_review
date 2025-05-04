import 'package:cloud_firestore/cloud_firestore.dart';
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

  Stream<QuerySnapshot> getfewCategoriePlace() {
    final categoriePlace =
        categorie.where('type', isEqualTo: 'place').limit(8).snapshots();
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
    List<String> equipements,
    List<String> images,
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
        'equipements': equipements,
        'images': images,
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
      if (doc.exists) {
        return {...doc.data()!, 'id': doc.id};
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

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

  Future<List<DocumentSnapshot>> searchLieuxByText(String searchText,
      {int limit = 10}) async {
    try {
      final searchLower = searchText.toLowerCase();

      final snapshot = await lieu.where('visibilite', isEqualTo: true).get();

      final filteredDocs = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final nom = (data['nom'] ?? '').toLowerCase();
        final description = (data['description'] ?? '').toLowerCase();
        final adresse = (data['adresse'] ?? '').toLowerCase();
        final ville = (data['ville'] ?? '').toLowerCase();

        return nom.contains(searchLower) ||
            description.contains(searchLower) ||
            adresse.contains(searchLower) ||
            ville.contains(searchLower);
      }).toList();

      if (filteredDocs.length > limit) {
        return filteredDocs.sublist(0, limit);
      }

      return filteredDocs;
    } catch (e) {
      print("Erreur lors de la recherche de lieux par texte: $e");
      return [];
    }
  }
}

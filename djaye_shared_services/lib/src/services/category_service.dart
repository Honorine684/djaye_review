import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:djaye_shared_services/src/models/category_model.dart';

class CategoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String collectionPath = 'categories';

  // Récupérer toutes les catégories
  Future<List<Map<String, dynamic>>> getAllCategories() async {
    try {
      final querySnapshot =
          await _firestore.collection(collectionPath).orderBy('order').get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des catégories: $e');
      return [];
    }
  }

  // Récupérer une catégorie par son ID
  Future<Map<String, dynamic>?> getCategoryById(String categoryId) async {
    try {
      final docSnapshot =
          await _firestore.collection(collectionPath).doc(categoryId).get();

      if (!docSnapshot.exists) {
        return null;
      }

      return {
        'id': docSnapshot.id,
        ...docSnapshot.data()!,
      };
    } catch (e) {
      print('Erreur lors de la récupération de la catégorie: $e');
      return null;
    }
  }

  // Ajout d'une nouvelle catégorie
  Future<String?> addCategory(Categorie categorie) async {
    try {
      if (categorie.idCategorie.isEmpty) {
        DocumentReference docRef =
            await _firestore.collection(collectionPath).add(categorie.toMap());

        final updatedCategorie = Categorie(
            idCategorie: docRef.id,
            nom: categorie.nom,
            type: categorie.type,
            description: categorie.description,
            order: categorie.order,
            image: categorie.image,
            couleur: categorie.couleur,
            );
        await docRef.set(updatedCategorie.toMap());
        return docRef.id;
      } else {
        await _firestore
            .collection(collectionPath)
            .doc(categorie.idCategorie)
            .set(categorie.toMap());
        return categorie.idCategorie;
      }
    } catch (e) {
      print("Erreur lors de l'ajout de la categorie: $e");
      rethrow;
    }
  }

  Future<void> updateCategory(Categorie categorie) async {
    try {
      if (categorie.idCategorie.isEmpty) {
        throw Exception(
            'L\'ID de la catégorie ne peut pas être vide pour une mise à jour');
      }

      await _firestore
          .collection(collectionPath)
          .doc(categorie.idCategorie)
          .update(categorie.toMap());
    } catch (e) {
      print('Erreur lors de la mise à jour de la catégorie: $e');
      rethrow;
    }
  }

  // Supprimer une catégorie
  Future<bool> deleteCategory(String categoryId) async {
    try {
      await _firestore.collection(collectionPath).doc(categoryId).delete();
      return true;
    } catch (e) {
      print('Erreur lors de la suppression de la catégorie: $e');
      return false;
    }
  }

  Future<bool> isCategoryCollectionEmpty() async {
    try {
      final querySnapshot =
          await _firestore.collection(collectionPath).limit(1).get();
      return querySnapshot.docs.isEmpty;
    } catch (e) {
      print('Erreur lors de la vérification de la collection: $e');
      return true; 
    }
  }

  // Ajouter plusieurs catégories en une seule fois (bulk insert)
  Future<bool> addMultipleCategories(List<Categorie> categories) async {
    try {
      final WriteBatch batch = _firestore.batch();

      for (final category in categories) {
        final docRef = category.idCategorie.isEmpty
            ? _firestore.collection(collectionPath).doc()
            : _firestore.collection(collectionPath).doc(category.idCategorie);

        if (category.idCategorie.isEmpty) {
          Categorie categoryUpdated = Categorie(
            idCategorie: docRef.id,
            nom: category.nom,
            type: category.type,
            description: category.description,
            order: category.order,
            image: category.image,
            couleur: category.couleur,
          );
          batch.set(docRef, categoryUpdated.toMap());
        } else {
          batch.set(docRef, category.toMap());
        }
      }

      await batch.commit();
      return true;
    } catch (e) {
      print('Erreur lors de l\'ajout des catégories: $e');
      return false;
    }
  }

 Future<void> initializeCategories() async {
  try {
    final bool isEmpty = await isCategoryCollectionEmpty();

    if (isEmpty) {
      print('Initialisation des catégories...');

      final List<Categorie> categories = [
        // Catégories de type "place"
        Categorie(
          idCategorie: "",
          nom: "Restaurant",
          type: "place",
          description: "Lieux où profiter de la gastronomie locale et internationale",
          order: 1,
          image: "restaurant.png",
          couleur: "#E74C3C",
        ),
        Categorie(
          idCategorie: "",
          nom: "Café",
          type: "place",
          description: "Endroits conviviaux pour prendre un café et une collation",
          order: 2,
          image: "cafe.png",
          couleur: "#2ECC71",
        ),
        Categorie(
          idCategorie: "",
          nom: "Bar & Lounge",
          type: "place",
          description: "Endroits pour se détendre et prendre un verre",
          order: 3,
          image: "bar.png",
          couleur: "#9B59B6",
        ),
        Categorie(
          idCategorie: "",
          nom: "Plage",
          type: "place",
          description: "Plages et bords de mer pour se relaxer",
          order: 4,
          image: "beach.png",
          couleur: "#3498DB",
        ),
        Categorie(
          idCategorie: "",
          nom: "Musée",
          type: "place",
          description: "Lieux d'exposition d'objets d'art et de culture",
          order: 5,
          image: "museum.png",
          couleur: "#34495E",
        ),
        Categorie(
          idCategorie: "",
          nom: "Boutique",
          type: "place",
          description: "Magasins pour faire du shopping",
          order: 6,
          image: "shop.png",
          couleur: "#1ABC9C",
        ),
        Categorie(
          idCategorie: "",
          nom: "Parc",
          type: "place",
          description: "Espaces verts pour se promener et se détendre",
          order: 7,
          image: "park.png",
          couleur: "#27AE60",
        ),
        Categorie(
          idCategorie: "",
          nom: "Hôtel",
          type: "place",
          description: "Lieux d'hébergement pour les voyageurs",
          order: 8,
          image: "hotel.png",
          couleur: "#F39C12",
        ),

        // Catégories de type "event"
        Categorie(
          idCategorie: "",
          nom: "Concert",
          type: "event",
          description: "Performances musicales live",
          order: 9,
          image: "concert.png",
          couleur: "#F1C40F",
        ),
        Categorie(
          idCategorie: "",
          nom: "Exposition",
          type: "event",
          description: "Expositions d'art et culturelles",
          order: 10,
          image: "exhibition.png",
          couleur: "#16A085",
        ),
        Categorie(
          idCategorie: "",
          nom: "Festival",
          type: "event",
          description: "Célébrations et festivals culturels",
          order: 11,
          image: "festival.png",
          couleur: "#E67E22",
        ),
        Categorie(
          idCategorie: "",
          nom: "Marché",
          type: "event",
          description: "Marchés temporaires et marchés de producteurs",
          order: 12,
          image: "market.png",
          couleur: "#D35400",
        ),
        Categorie(
          idCategorie: "",
          nom: "Atelier",
          type: "event",
          description: "Ateliers et cours pratiques",
          order: 13,
          image: "workshop.png",
          couleur: "#8E44AD",
        ),
        Categorie(
          idCategorie: "",
          nom: "Spectacle",
          type: "event",
          description: "Performances théâtrales et spectacles vivants",
          order: 14,
          image: "show.png",
          couleur: "#2980B9",
        ),
        Categorie(
          idCategorie: "",
          nom: "Sport",
          type: "event",
          description: "Événements sportifs et activités physiques",
          order: 15,
          image: "sport.png",
          couleur: "#C0392B",
        ),
      ];

      final result = await addMultipleCategories(categories);

      if (result) {
        print('Catégories initialisées avec succès!');
      } else {
        print('Erreur lors de l\'initialisation des catégories.');
      }
    } else {
      print('Les catégories sont déjà initialisées.');
    }
  } catch (e) {
    print('Erreur lors de l\'initialisation des catégories: $e');
  }
}

Future<void> initializeCategories2() async {
  try {
    final bool isEmpty = await isCategoryCollectionEmpty();

    if (isEmpty) {
      print('Initialisation des catégories...');

      final List<Categorie> categories = [
        // Catégories de type "place"
        Categorie(
          idCategorie: "",
          nom: "Restaurant",
          type: "place",
          description: "Lieux où profiter de la gastronomie locale et internationale",
          order: 1,
          image: "restaurant.png",
          couleur: "#FF5E7A", // Rose-rouge vif - harmonieux avec 🍽️
        ),
        Categorie(
          idCategorie: "",
          nom: "Café",
          type: "place",
          description: "Endroits conviviaux pour prendre un café et une collation",
          order: 2,
          image: "cafe.png",
          couleur: "#795548", // Marron café - parfait avec ☕
        ),
        Categorie(
          idCategorie: "",
          nom: "Bar & Lounge",
          type: "place",
          description: "Endroits pour se détendre et prendre un verre",
          order: 3,
          image: "bar.png",
          couleur: "#5B86E5", // Bleu-violet - s'associe bien avec 🍻
        ),
        Categorie(
          idCategorie: "",
          nom: "Plage",
          type: "place",
          description: "Plages et bords de mer pour se relaxer",
          order: 4,
          image: "beach.png",
          couleur: "#00C9FF", // Bleu turquoise - rappelle l'eau/mer pour 🏖️
        ),
        Categorie(
          idCategorie: "",
          nom: "Musée",
          type: "place",
          description: "Lieux d'exposition d'objets d'art et de culture",
          order: 5,
          image: "museum.png",
          couleur: "#B721FF", // Violet - élégant pour 🏛️
        ),
        Categorie(
          idCategorie: "",
          nom: "Boutique",
          type: "place",
          description: "Magasins pour faire du shopping",
          order: 6,
          image: "shop.png",
          couleur: "#FF6B81", // Rose - joyeux pour 🛍️
        ),
        Categorie(
          idCategorie: "",
          nom: "Parc",
          type: "place",
          description: "Espaces verts pour se promener et se détendre",
          order: 7,
          image: "park.png",
          couleur: "#56AB2F", // Vert vif - naturel pour 🌳
        ),
        Categorie(
          idCategorie: "",
          nom: "Hôtel",
          type: "place",
          description: "Lieux d'hébergement pour les voyageurs",
          order: 8,
          image: "hotel.png",
          couleur: "#FF9945", // Orange doré - chaleureux pour 🏨
        ),
        Categorie(
          idCategorie: "",
          nom: "Cinéma",
          type: "place",
          description: "Salles de projection de films",
          order: 9,
          image: "cinema.png",
          couleur: "#E91E63", // Rose foncé - ambiance cinéma pour 🎬
        ),
        Categorie(
          idCategorie: "",
          nom: "Spa",
          type: "place",
          description: "Lieux de détente et de bien-être",
          order: 10,
          image: "spa.png",
          couleur: "#9C27B0", // Violet relaxant pour 💆
        ),

        // Catégories de type "event"
        Categorie(
          idCategorie: "",
          nom: "Concert",
          type: "event",
          description: "Performances musicales live",
          order: 11,
          image: "concert.png",
          couleur: "#FF4081", // Rose vif - énergique pour 🎵
        ),
        Categorie(
          idCategorie: "",
          nom: "Exposition",
          type: "event",
          description: "Expositions d'art et culturelles",
          order: 12,
          image: "exhibition.png",
          couleur: "#21D4FD", // Bleu clair - artistique pour 🎨
        ),
        Categorie(
          idCategorie: "",
          nom: "Festival",
          type: "event",
          description: "Célébrations et festivals culturels",
          order: 13,
          image: "festival.png",
          couleur: "#FFC837", // Jaune-orange - festif pour 🎪
        ),
        Categorie(
          idCategorie: "",
          nom: "Marché",
          type: "event",
          description: "Marchés temporaires et marchés de producteurs",
          order: 14,
          image: "market.png",
          couleur: "#FF5722", // Orange-rouge - dynamique pour 🛒
        ),
        Categorie(
          idCategorie: "",
          nom: "Atelier",
          type: "event",
          description: "Ateliers et cours pratiques",
          order: 15,
          image: "workshop.png",
          couleur: "#8D6E63", // Marron - artisanal pour 🔨
        ),
        Categorie(
          idCategorie: "",
          nom: "Spectacle",
          type: "event",
          description: "Performances théâtrales et spectacles vivants",
          order: 16,
          image: "show.png",
          couleur: "#7C4DFF", // Violet indigo - théâtral pour 🎭
        ),
        Categorie(
          idCategorie: "",
          nom: "Sport",
          type: "event",
          description: "Événements sportifs et activités physiques",
          order: 17,
          image: "sport.png",
          couleur: "#43A047", // Vert terrain - sportif pour ⚽
        ),
        Categorie(
          idCategorie: "",
          nom: "Soirée",
          type: "event",
          description: "Événements nocturnes et fêtes",
          order: 18, 
          image: "party.png",
          couleur: "#9C27B0", // Violet - festif pour 🎉
        ),
        Categorie(
          idCategorie: "",
          nom: "Gastronomie",
          type: "event",
          description: "Événements culinaires et dégustations",
          order: 19,
          image: "gastronomy.png",
          couleur: "#FF9800", // Orange - gourmand pour 🍲
        ),
      ];

      final result = await addMultipleCategories(categories);

      if (result) {
        print('Catégories initialisées avec succès!');
      } else {
        print('Erreur lors de l\'initialisation des catégories.');
      }
    } else {
      print('Les catégories sont déjà initialisées.');
    }
  } catch (e) {
    print('Erreur lors de l\'initialisation des catégories: $e');
  }
}
}

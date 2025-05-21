import 'package:cloud_firestore/cloud_firestore.dart';

class Lieu {
  final String id;
  final String? adminId;
  final String? adminNom;
  final String nom;
  final String description;
  final String categorieId;
  final String categorieNom;
  final String adresse;
  final String ville;
  final String? quartier; 
  final GeoPoint position;
  final double prixEntree;
  final String? numeroTelephone;
  final List<String>? equipements;
  final List<String?>? images;
  final List<String?>? videos;
  final List<String?>? tags;
  final String photoCouverture;
  final String heureOuverture;
  final String etat;
  final String partenaireId;
  final String partenaireNom;
  final String disponibiliteMenu;
  final int views;
  final bool visibilite;
  final List<String> followers;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  Lieu({
    required this.id,
    this.adminId,
    this.adminNom,
    required this.nom,
    required this.description,
    required this.categorieId,
    required this.categorieNom,
    required this.adresse,
    required this.ville,
    this.quartier, 
    required this.position,
    required this.prixEntree,
    this.numeroTelephone,
    this.equipements,
    this.images,
    this.videos,
    this.tags,
    required this.photoCouverture,
    required this.heureOuverture,
    this.etat = "sans partenaire",
    this.partenaireId = '',
    this.partenaireNom = '',
    this.disponibiliteMenu = "non disponible",
    this.views = 0,
    this.visibilite = true,
    this.followers = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory Lieu.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Lieu(
      id: doc.id,
      adminId: data['adminId'] ?? '',
      adminNom: data['adminNom'] ?? '',
      nom: data['nom'] ?? '',
      description: data['description'] ?? '',
      categorieId: data['categorieId'] ?? '',
      categorieNom: data['categorieNom'] ?? '',
      adresse: data['adresse'] ?? '',
      ville: data['ville'] ?? '',
      quartier: data['quartier'] ?? '',
      position: data['position'] ?? GeoPoint(0, 0),
      prixEntree: (data['prixEntree'] ?? 0).toDouble(),
      numeroTelephone: data['numeroTelephone'] ?? '',
      equipements: List<String>.from(data['equipements'] ?? []),
      images: List<String>.from(data['images'] ?? []),
      videos: List<String>.from(data['videos'] ?? []),
      tags: List<String>.from(data['tags'] ?? []),
      photoCouverture: data['photoCouverture'] ?? '',
      heureOuverture: data['heureOuverture'] ?? '',
      etat: data['etat'] ?? 'sans partenaire',
      partenaireId: data['partenaireId'] ?? '',
      partenaireNom: data['partenaireNom'] ?? '',
      disponibiliteMenu: data['disponibiliteMenu'] ?? 'non disponible',
      views: data['views'] ?? 0,
      visibilite: data['visibilite'] ?? true,
      followers: List<String>.from(data['followers'] ?? []),
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'adminId': adminId,
      'adminNom': adminNom,
      'nom': nom,
      'description': description,
      'categorieId': categorieId,
      'categorieNom': categorieNom,
      'adresse': adresse,
      'ville': ville,
      'quartier': quartier,
      'position': position,
      'prixEntree': prixEntree,
      'numeroTelephone': numeroTelephone,
      'equipements': equipements,
      'images': images,
      'videos': videos,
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
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}




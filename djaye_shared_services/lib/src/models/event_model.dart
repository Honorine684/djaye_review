class Event {
  final String id;
  final String nom;
  final String description;
  final String lieuId;
  final String lieuNom;
  final double latitude;
  final double longitude;
  final String adresse;
  final String ville;
  final String categorieId;
  final String categorieNom;
  final DateTime dateDebut;
  final DateTime dateFin;
  final double prixEntree;
  final String photoCouverture;
  final List<String> images;
  final List<String> equipements;
  final String etat;
  final String organisateurId;
  final String organisateurNom;
  final DateTime createdAt;

  Event({
    required this.id,
    required this.nom,
    required this.description,
    required this.lieuId,
    required this.lieuNom,
    required this.latitude,
    required this.longitude,
    required this.adresse,
    required this.ville,
    required this.categorieId,
    required this.categorieNom,
    required this.dateDebut,
    required this.dateFin,
    required this.prixEntree,
    required this.photoCouverture,
    required this.images,
    required this.equipements,
    this.etat = "actif",
    required this.organisateurId,
    required this.organisateurNom,
    required this.createdAt,
  });

  factory Event.fromMap(Map<String, dynamic> data, String id) {
    return Event(
      id: id,
      nom: data['nom'] ?? '',
      description: data['description'] ?? '',
      lieuId: data['lieuId'] ?? '',
      lieuNom: data['lieuNom'] ?? '',
      latitude: data['latitude'] ?? 0.0,
      longitude: data['longitude'] ?? 0.0,
      adresse: data['adresse'] ?? '',
      ville: data['ville'] ?? '',
      categorieId: data['categorieId'] ?? '',
      categorieNom: data['categorieNom'] ?? '',
      dateDebut: data['dateDebut']?.toDate() ?? DateTime.now(),
      dateFin: data['dateFin']?.toDate() ?? DateTime.now(),
      prixEntree: data['prixEntree'] ?? 0.0,
      photoCouverture: data['photoCouverture'] ?? '',
      images: List<String>.from(data['images'] ?? []),
      equipements: List<String>.from(data['equipements'] ?? []),
      etat: data['etat'] ?? 'actif',
      organisateurId: data['organisateurId'] ?? '',
      organisateurNom: data['organisateurNom'] ?? '',
      createdAt: data['createdAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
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
      'photoCouverture': photoCouverture,
      'images': images,
      'equipements': equipements,
      'etat': etat,
      'organisateurId': organisateurId,
      'organisateurNom': organisateurNom,
    };
  }
}
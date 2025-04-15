class Categorie {
  String idCategorie;
  String nom;
  String? type;
  String? description;
  int? order;
  String? image;
  String? couleur;

  Categorie({
    required this.idCategorie,
    required this.nom,
    this.type,
    this.description,
    this.order,
    this.image,
    this.couleur,
  });

  factory Categorie.fromMap(Map<String, dynamic> data) {
    return Categorie(
      idCategorie: data['idCategorie'] ?? '',
      nom: data['nom'] ?? '',
      type: data['type'] ?? '',
      description: data['description'] ?? '',
      order: data['order'] ?? '',
      image: data['image'] ?? '',
      couleur: data['couleur'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idCategorie': idCategorie,
      'nom': nom,
      'type': type,
      'description': description,
      'order': order,
      'image': image,
      'couleur': couleur,
    };
  }
}

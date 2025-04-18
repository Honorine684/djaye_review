class Ticket {
  String? id;
  final String eventId;
  final String nom;
  final String type;
  final double prix;
  final String description;
  final int quantite;
  final DateTime dateDebutVente;
  final DateTime dateFinVente;
  final List<String> avantages;


  Ticket({
    this.id,
    required this.eventId,
    required this.nom,
    required this.type,
    required this.prix,
    required this.description,
    required this.quantite,
    required this.dateDebutVente,
    required this.dateFinVente,
    this.avantages = const [],

  });

  Map<String, dynamic> toMap() {
    return {
      'eventId': eventId,
      'nom': nom,
      'type': type,
      'price': prix,
      'description': description,
      'quantity': quantite,
      'dateDebutVente': dateDebutVente,
      'dateFinVente': dateFinVente,
      'avantages': avantages,

    };
  }
}
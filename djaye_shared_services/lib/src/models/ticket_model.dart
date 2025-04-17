class Ticket {
  String? id;
  final String eventId;
  final String name;
  final String type;
  final double price;
  final String description;
  final int quantity;
  final DateTime salesStart;
  final DateTime salesEnd;
  final List<String> perks;
  final int? minOrder;
  final int? maxOrder;

  Ticket({
    this.id,
    required this.eventId,
    required this.name,
    required this.type,
    required this.price,
    required this.description,
    required this.quantity,
    required this.salesStart,
    required this.salesEnd,
    this.perks = const [],
    this.minOrder,
    this.maxOrder,
  });

  Map<String, dynamic> toMap() {
    return {
      'eventId': eventId,
      'name': name,
      'type': type,
      'price': price,
      'description': description,
      'quantity': quantity,
      'salesStart': salesStart,
      'salesEnd': salesEnd,
      'perks': perks,
      'minOrder': minOrder,
      'maxOrder': maxOrder,
    };
  }
}
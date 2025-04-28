import 'dart:io';

class MenuItem {
  String name;
  double price;
  String category;
  String? description;
  File? image;
  String? imageUrl; 

  MenuItem({
    required this.name,
    required this.price,
    required this.category,
    this.description,
    this.image,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
      'description': description,
      'imageUrl': imageUrl, 
    };
  }
  factory MenuItem.fromMap(Map<String, dynamic> map) {
    return MenuItem(
      name: map['name'] ?? '',
      price: (map['price'] ?? 0) / 1.0, 
      category: map['category'] ?? '',
      description: map['description'],
      imageUrl: map['imageUrl'],
    );
  }
}
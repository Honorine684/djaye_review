import 'package:cloud_firestore/cloud_firestore.dart';

class Partner {
  final String? id;
  final String userId;
  final String entityId;
  final String businessName;
  final String businessType;
  final String email;
  final String phone;
  final String niveauPartenariat;
  final DateTime datePartenariatDebut;
  final DateTime datePartenariatFin;
  final double tauxCommission;
  final String status;
  final String entityName;
  final String entityAddress;

  Partner({
    this.id,
    required this.userId,
    required this.entityId,
    required this.businessName,
    required this.businessType,
    required this.email,
    required this.phone,
    required this.niveauPartenariat,
    required this.datePartenariatDebut,
    required this.datePartenariatFin,
    required this.tauxCommission,
    required this.entityName,
    required this.entityAddress,
    this.status = 'En attente',
  });

  factory Partner.fromFirestore(Map<String, dynamic> data) {
    return Partner(
      id: data['id'],
      userId: data['userId'],
      entityId: data['entityId'],
      businessName: data['nom'] ?? 'Nom inconnu',
      businessType: data['businessType'] ?? 'Type inconnu',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      niveauPartenariat: data['niveauPartenariat'] ?? 'Standard',
      datePartenariatDebut: (data['datePartenariatDebut'] as Timestamp).toDate(),
      datePartenariatFin: (data['datePartenariatFin'] as Timestamp).toDate(),
      tauxCommission: (data['tauxCommission'] ?? 0).toDouble(),
      status: data['status'] ?? 'En attente',
      entityName: data['entityName'] ?? 'Entité inconnue',
      entityAddress: data['entityAddress'] ?? 'Adresse inconnue',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'entityId': entityId,
      'nom': businessName,
      'businessType': businessType,
      'email': email,
      'phone': phone,
      'niveauPartenariat': niveauPartenariat,
      'datePartenariatDebut': datePartenariatDebut,
      'datePartenariatFin': datePartenariatFin,
      'tauxCommission': tauxCommission,
      'status': status,
    };
  }
}
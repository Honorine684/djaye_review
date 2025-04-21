import 'package:intl/intl.dart';

class Transaction {
  final String id;
  final String userId;
  final double amount;
  final String type; // "Rechargement", "Paiement parcours", etc.
  final String date;
  final String reference;
  final String status; // "Réussi", "En attente", "Échoué"
  final String? method; // "KKiaPay", "Solde", etc.
  final String? description;

  Transaction({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.date,
    required this.reference,
    required this.status,
    this.method,
    this.description,
  });

  factory Transaction.fromMap(Map<String, dynamic> data) {
    return Transaction(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      type: data['type'] ?? '',
      date: data['date'] ?? '',
      reference: data['reference'] ?? '',
      status: data['status'] ?? '',
      method: data['method'],
      description: data['description'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'amount': amount,
      'type': type,
      'date': date,
      'reference': reference,
      'status': status,
      'method': method,
      'description': description,
    };
  }

  // Méthode pour convertir en format d'affichage
  Map<String, dynamic> toDisplayMap() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'date': _formatDate(date),
      'status': status,
      'method': method,
      'reference': reference,
      'description': description
    };
  }

  String _formatDate(String isoDate) {
    try {
      final DateTime dateTime = DateTime.parse(isoDate);
      return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
    } catch (e) {
      return isoDate; 
    }
  }
}
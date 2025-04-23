import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/models/transaction.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class TransactionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Uuid _uuid = Uuid();

  // Récupérer toutes les transactions d'un utilisateur
  Future<List<Transaction>> getUserTransactions() async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }

      final snapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: currentUser.uid)
          .orderBy('date', descending: true)
          .get();

      return snapshot.docs
          .map((doc) {
            final data = doc.data();
            data['id'] = doc.id; // Ajouter l'ID du document
            return Transaction.fromMap(data);
          })
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des transactions: $e');
      return [];
    }
  }

  // Créer une nouvelle transaction
  Future<String> createTransaction({
    required double amount,
    required String type,
    required String reference,
    required String status,
    String? method,
    String? description,
  }) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }

      final String id = _uuid.v4();
      final String date = DateTime.now().toIso8601String();

      final Map<String, dynamic> transactionData = {
        'userId': currentUser.uid,
        'amount': amount,
        'type': type,
        'date': date,
        'reference': reference,
        'status': status,
        'method': method,
        'description': description,
      };

      // Ajouter la transaction à Firestore
      await _firestore.collection('transactions').doc(id).set(transactionData);

      // Si c'est un rechargement et qu'il est réussi, mettre à jour le solde de l'utilisateur
      if (type == 'Rechargement' && status == 'Réussi') {
        await _updateUserBalance(amount);
      }
      // Si c'est un paiement et qu'il est réussi, réduire le solde de l'utilisateur
      else if (type.startsWith('Paiement') && status == 'Réussi') {
        await _updateUserBalance(-amount); // Montant négatif pour un paiement
      }

      return id;
    } catch (e) {
      print('Erreur lors de la création de la transaction: $e');
      throw e;
    }
  }

  // Mettre à jour le statut d'une transaction
  Future<void> updateTransactionStatus(String transactionId, String newStatus) async {
    try {
      // Récupérer la transaction actuelle
      final docSnapshot = await _firestore.collection('transactions').doc(transactionId).get();
      if (!docSnapshot.exists) {
        throw Exception('Transaction non trouvée');
      }

      final transactionData = docSnapshot.data()!;
      final oldStatus = transactionData['status'];
      final amount = transactionData['amount'];
      final type = transactionData['type'];

      // Mettre à jour le statut
      await _firestore.collection('transactions').doc(transactionId).update({
        'status': newStatus,
      });

      // Si le statut passe de "En attente" à "Réussi", mettre à jour le solde
      if (oldStatus == 'En attente' && newStatus == 'Réussi') {
        if (type == 'Rechargement') {
          await _updateUserBalance(amount);
        } else if (type.startsWith('Paiement')) {
          await _updateUserBalance(-amount);
        }
      }
      // Si le statut passe de "Réussi" à "Échoué", annuler la mise à jour du solde
      else if (oldStatus == 'Réussi' && newStatus == 'Échoué') {
        if (type == 'Rechargement') {
          await _updateUserBalance(-amount);
        } else if (type.startsWith('Paiement')) {
          await _updateUserBalance(amount);
        }
      }
    } catch (e) {
      print('Erreur lors de la mise à jour du statut de la transaction: $e');
      throw e;
    }
  }

  // Mettre à jour le solde d'un utilisateur
  Future<void> _updateUserBalance(double amount) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }

      await _firestore.collection('users').doc(currentUser.uid).update({
        'solde': FieldValue.increment(amount),
      });
    } catch (e) {
      print('Erreur lors de la mise à jour du solde: $e');
      throw e;
    }
  }

  // Vérifier si l'utilisateur a suffisamment de solde
  Future<bool> hasEnoughBalance(double amount) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }

      final docSnapshot = await _firestore.collection('users').doc(currentUser.uid).get();
      if (!docSnapshot.exists) {
        throw Exception('Utilisateur non trouvé');
      }

      final double solde = (docSnapshot.data()?['solde'] ?? 0).toDouble();
      return solde >= amount;
    } catch (e) {
      print('Erreur lors de la vérification du solde: $e');
      return false;
    }
  }

  // Obtenir le solde actuel de l'utilisateur
  Future<double> getUserBalance() async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }

      final docSnapshot = await _firestore.collection('users').doc(currentUser.uid).get();
      if (!docSnapshot.exists) {
        throw Exception('Utilisateur non trouvé');
      }

      return (docSnapshot.data()?['solde'] ?? 0).toDouble();
    } catch (e) {
      print('Erreur lors de la récupération du solde: $e');
      return 0.0;
    }
  }
}
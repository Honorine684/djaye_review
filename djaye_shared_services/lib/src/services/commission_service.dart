import 'package:cloud_firestore/cloud_firestore.dart';

class CommissionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Récupérer les paramètres de commission
  Future<Map<String, dynamic>> getCommissionSettings() async {
    try {
      final doc = await _firestore.collection('settings').doc('commissions').get();
      return doc.data() ?? {
        'eventCommission': 5.0,
        'placeCommission': 5.0,
        'minEventCommission': 500,
        'minPlaceCommission': 500,
      };
    } catch (e) {
      print('Erreur lors de la récupération des commissions: $e');
      throw e;
    }
  }

  // Mettre à jour les commissions
  Future<void> updateCommissions({
    required double eventCommission,
    required double placeCommission,
    required double minEventCommission,
    required double minPlaceCommission,
  }) async {
    try {
      await _firestore.collection('settings').doc('commissions').set({
        'eventCommission': eventCommission,
        'placeCommission': placeCommission,
        'minEventCommission': minEventCommission,
        'minPlaceCommission': minPlaceCommission,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Erreur lors de la mise à jour des commissions: $e');
      throw e;
    }
  }

  // Calculer la commission pour un événement
  Future<double> calculateEventCommission(double amount) async {
    final settings = await getCommissionSettings();
    final commission = amount * (settings['eventCommission'] / 100);
    return commission > settings['minEventCommission'] 
        ? commission 
        : settings['minEventCommission'].toDouble();
  }

  // Calculer la commission pour un lieu
  Future<double> calculatePlaceCommission(double amount) async {
    final settings = await getCommissionSettings();
    final commission = amount * (settings['placeCommission'] / 100);
    return commission > settings['minPlaceCommission'] 
        ? commission 
        : settings['minPlaceCommission'].toDouble();
  }
}
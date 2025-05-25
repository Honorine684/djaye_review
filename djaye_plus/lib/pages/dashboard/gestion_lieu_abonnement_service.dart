import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LieuService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _notificationsPlugin = 
      FlutterLocalNotificationsPlugin();

  // Initialisation des notifications
  Future<void> initNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    final InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    
    await _notificationsPlugin.initialize(initializationSettings);
  }

  // Vérifier les lieux qui arrivent en fin de période gratuite
  Future<void> verifierPeriodesGratuites() async {
    final cinqMoisAvant = DateTime.now().subtract(const Duration(days: 150));
    final lieux = await _firestore.collection('lieux')
      .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(cinqMoisAvant))
      .where('periodeGratuiteFinie', isEqualTo: false)
      .get();

    for (final doc in lieux.docs) {
      final data = doc.data();
      final dateActivation = (data['createdAt'] as Timestamp).toDate();
      final finPeriode = DateTime(
        dateActivation.year,
        dateActivation.month + 5,
        dateActivation.day,
      );

      if (DateTime.now().isAfter(finPeriode.subtract(const Duration(days: 15)))) {
        // Envoyer notification 15 jours avant
        await _envoyerNotification(
          doc.id,
          'Fin de période gratuite',
          'Votre lieu sera bientôt soumis à une commission de 5000 FCFA/mois',
        );
        await doc.reference.update({
          'derniereNotif': FieldValue.serverTimestamp(),
        });
      }

      if (DateTime.now().isAfter(finPeriode)) {
        await doc.reference.update({
          'periodeGratuiteFinie': true,
          'prochaineEcheance': Timestamp.fromDate(finPeriode.add(const Duration(days: 30)))});
        };

        
    }}
    
  

  // Envoyer une notification
  Future<void> _envoyerNotification(String lieuId, String titre, String corps) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'channel_id',
      'Fin période gratuite',
      importance: Importance.max,
      priority: Priority.high,
    );
    
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
    
    await _notificationsPlugin.show(
      0,
      titre,
      corps,
      platformChannelSpecifics,
      payload: 'lieu_$lieuId',
    );
  }

  // Désactiver un lieu non payant
  Future<void> desactiverLieuSiImpaye(String lieuId) async {
    final doc = await _firestore.collection('lieux').doc(lieuId).get();
    final data = doc.data();
    
    if (data?['periodeGratuiteFinie'] == true && 
        data?['prochaineEcheance'] != null &&
        DateTime.now().isAfter((data?['prochaineEcheance'] as Timestamp).toDate())) {
      await _firestore.collection('lieux').doc(lieuId).update({
        'visibilite': false,
      });
      await _envoyerNotification(
        lieuId,
        'Lieu désactivé',
        'Votre lieu a été désactivé pour non-paiement',
      );
    }
  }

  Future<void> toggleVisibiliteLieu(String lieuId, bool visibilite) async {
    await _firestore.collection('lieux').doc(lieuId).update({
      'visibilite': visibilite,
    });
  }
Future<QuerySnapshot> getLieuxAdmin() async {
  return await _firestore.collection('lieux')
    .orderBy('createdAt', descending: true)
    .get();
}
  }


import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

/// Service pour gérer la présence en ligne d'un utilisateur
class UserPresenceService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseDatabase _database;
  DatabaseReference? _userStatusRef;
  StreamSubscription<DatabaseEvent>? _statusSubscription;
  
  UserPresenceService._internal(this._auth, this._firestore, this._database);

  static Future<UserPresenceService> initialize() async {
    return UserPresenceService._internal(
      FirebaseAuth.instance, 
      FirebaseFirestore.instance,
      FirebaseDatabase.instance
    );
  }

  /// Démarre le suivi de la présence pour l'utilisateur connecté
  Future<void> startTracking() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    // Référence à la présence de l'utilisateur dans Realtime Database
    _userStatusRef = _database.ref().child('status').child(currentUser.uid);
    
    // Configurer la déconnexion automatique
    _database.ref('.info/connected').onValue.listen((event) {
      if (event.snapshot.value == false) {
        return;
      }

      _userStatusRef?.onDisconnect().update({
        'isOnline': false,
        'lastSeen': ServerValue.timestamp,
      }).then((_) {
        // Quand connecté, mettre à jour le statut en ligne
        _userStatusRef?.update({
          'isOnline': true,
          'lastSeen': ServerValue.timestamp,
        });
      });
    });
    
    // Écouter les changements de statut et les synchroniser avec Firestore
    _statusSubscription = _userStatusRef?.onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data != null) {
        _updateFirestoreStatus(data);
      }
    });
    
    // Définir l'état initial
    await _userStatusRef?.update({
      'isOnline': true,
      'lastSeen': ServerValue.timestamp,
    });
  }

  /// Met à jour le statut de l'utilisateur dans Firestore
  Future<void> _updateFirestoreStatus(Map<dynamic, dynamic> statusData) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;
    
    await _firestore.collection('users').doc(currentUser.uid).update({
      'isOnline': statusData['isOnline'] ?? false,
      'lastSeen': statusData['lastSeen'] != null 
          ? Timestamp.fromMillisecondsSinceEpoch(statusData['lastSeen'] as int)
          : FieldValue.serverTimestamp(),
    });
  }

  /// Mettre manuellement le statut à hors ligne
  Future<void> setOffline() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;
    
    await _userStatusRef?.update({
      'isOnline': false,
      'lastSeen': ServerValue.timestamp,
    });
  }

  /// Nettoyer les ressources lors de la déconnexion
  void dispose() {
    _statusSubscription?.cancel();
  }
}
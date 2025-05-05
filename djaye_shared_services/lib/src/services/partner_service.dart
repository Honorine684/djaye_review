import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_shared_services/src/models/partner_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PartnerService with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  

  List<Partner> _partners = [];
  List<Partner> get partners => _partners;

  Stream<List<Partner>> get partnersStream {
    return _firestore
        .collection('partenariats')
        .snapshots()
        .asyncMap((snapshot) async {
      final List<Partner> loadedPartners = [];

      for (final doc in snapshot.docs) {
        try {
          final partner = await _getPartnerFromPartenariat(doc);
          loadedPartners.add(partner);
        } catch (e) {
          debugPrint('Error loading partner: $e');
        }
      }

      _partners = loadedPartners;
      return loadedPartners;
    });
  }

  Future<Partner> _getPartnerFromPartenariat(DocumentSnapshot partenariatDoc) async {
    final userId = partenariatDoc['userId'];
    final entityId = partenariatDoc['entityId'];
    final entityType = partenariatDoc['entityType'];

    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      throw Exception('Utilisateur non trouver');
    }

    final entityDoc = await _firestore.collection(entityType == 'lieu' ? 'lieux' : 'evenements').doc(entityId).get();
    if (!entityDoc.exists) {
      throw Exception('Entity not found');
    }

    return Partner.fromFirestore({
      ...userDoc.data()!,
      ...partenariatDoc.data()! as Map<String, dynamic>,
      'entityName': entityDoc['nom'],
      'entityAddress': entityDoc['adresse'],
      'id': partenariatDoc.id,
      'userId': userId,
      'entityId': entityId,
    });
  }

  Future<AuthCredential?> _getReauthCredential({
    required String email,
    required String password,
  }) async {
    try {
      return EmailAuthProvider.credential(email: email, password: password);
    } catch (e) {
      debugPrint('Erreur de création des credentials: $e');
      return null;
    }
  }

 Future<void> deletePartner({
  required String partnerId,
  required String email,
  required String password,
}) async {
  try {
    final partenariatDoc = await _firestore.collection('partenariats').doc(partnerId).get();
    if (!partenariatDoc.exists) throw Exception('Partenariat non trouvé');

    final user = _auth.currentUser;
    final isCurrentUser = user != null && user.email == email;
    
    if (isCurrentUser) {
      final credential = await _getReauthCredential(email: email, password: password);
      if (credential == null) throw Exception('Authentification requise');
      await user.reauthenticateWithCredential(credential);
    }

    final entityId = partenariatDoc.data()?['entityId'];
    final entityType = partenariatDoc.data()?['entityType'];
    
    await _firestore.collection(entityType == 'lieu' ? 'lieux' : 'evenements')
      .doc(entityId).update({
        'partenaireId': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

    await _firestore.collection('partenariats').doc(partnerId).delete();
    
    final userId = partenariatDoc.data()?['userId'];
    if (userId != null) {
      await _firestore.collection('users').doc(userId).delete();
    }

    if (isCurrentUser) {
      await user.delete();
      await _auth.signOut();
    }

    await refreshPartners();
  } catch (e) {
    debugPrint('Erreur de suppression: $e');
    rethrow;
  }
}


Future<void> refreshPartners() async {
    try {
      final snapshot = await _firestore.collection('partenariats').get();
      final List<Partner> loadedPartners = [];

      for (final doc in snapshot.docs) {
        final partner = await _getPartnerFromPartenariat(doc);
        loadedPartners.add(partner);
      }

      _partners = loadedPartners;
      notifyListeners();
    } catch (e) {
      debugPrint('Erreur de rafraichissement du partenaire: $e');
      rethrow;
    }
  }

  Future<void> addPartner({
    required String businessName,
    required String businessType,
    required String email,
    required String phone,
    required String niveauPartenariat,
    required DateTime datePartenariatDebut,
    required DateTime datePartenariatFin,
    required double tauxCommission,
    required String entityId,
    required String entityType,
    String? password,
  }) async {
    try {
      final createdUser = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password ?? 'defaultPassword123',
      );

      await _firestore.collection('users').doc(createdUser.user!.uid).set({
        'nom': businessName,
        'email': email,
        'phone': phone,
        'role': 'partenaire',
        'businessType': businessType,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection(entityType == 'lieu' ? 'lieux' : 'evenements').doc(entityId).update({
        'partenaireId': createdUser.user!.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('partenariats').add({
        'userId': createdUser.user!.uid,
        'entityId': entityId,
        'entityType': entityType,
        'niveauPartenariat': niveauPartenariat,
        'datePartenariatDebut': datePartenariatDebut,
        'datePartenariatFin': datePartenariatFin,
        'tauxCommission': tauxCommission,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await refreshPartners();
    } catch (e) {
      debugPrint('Erreur d\'ajout du partenaire: $e');
      rethrow;
    }
  }

  Future<void> updatePartner({
    required String partnerId,
    required String businessName,
    required String businessType,
    required String email,
    required String phone,
    required String niveauPartenariat,
    required DateTime datePartenariatDebut,
    required DateTime datePartenariatFin,
    required double tauxCommission,
  }) async {
    try {
      final partenariatDoc = await _firestore.collection('partenariats').doc(partnerId).get();
      if (!partenariatDoc.exists) {
        throw Exception('Partenariat not found');
      }

      final userId = partenariatDoc['userId'];

      await _firestore.collection('users').doc(userId).update({
        'nom': businessName,
        'email': email,
        'phone': phone,
        'businessType': businessType,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('partenariats').doc(partnerId).update({
        'niveauPartenariat': niveauPartenariat,
        'datePartenariatDebut': datePartenariatDebut,
        'datePartenariatFin': datePartenariatFin,
        'tauxCommission': tauxCommission,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await refreshPartners();
    } catch (e) {
      debugPrint('Erreur de modification du partenaire: $e');
      rethrow;
    }
  }

  Future<void> changePartnerStatus(String partnerId, String newStatus) async {
    try {
      await _firestore.collection('partenariats').doc(partnerId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await refreshPartners();
    } catch (e) {
      debugPrint('Error changing partner status: $e');
      rethrow;
    }
  }

 

  List<Partner> getPartnersByStatus(String status) {
    return _partners.where((partner) => partner.status == status).toList();
  }

  Partner? getPartnerById(String partnerId) {
    try {
      return _partners.firstWhere((partner) => partner.id == partnerId);
    } catch (e) {
      return null;
    }
  }
}
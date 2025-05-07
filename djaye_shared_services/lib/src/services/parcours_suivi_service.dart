import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:djaye_shared_services/src/models/parcours_suivi_model.dart';

class ParcoursSuiviService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  final CollectionReference _parcoursSuivisCollection =
      FirebaseFirestore.instance.collection('parcours_suivis');
  final CollectionReference _etapesSuiviesCollection =
      FirebaseFirestore.instance.collection('etapes_suivies');

  Future<ParcoursSuivi?> demarrerParcours(Parcours parcours) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }

      
      final existingQuery = await _parcoursSuivisCollection
          .where('parcoursId', isEqualTo: parcours.id)
          .where('userId', isEqualTo: currentUser.uid)
          .where('status', isEqualTo: 'en_cours')
          .limit(1)
          .get();

      ParcoursSuivi parcoursSuivi;

      if (existingQuery.docs.isNotEmpty) {
        
        parcoursSuivi = ParcoursSuivi.fromSnapshot(existingQuery.docs.first);
      } else {
        
        final newParcoursSuiviRef = await _parcoursSuivisCollection.add({
          'parcoursId': parcours.id,
          'userId': currentUser.uid,
          'dateDebut': FieldValue.serverTimestamp(),
          'dateFin': null,
          'etapesCompletees': [],
          'status': 'en_cours',
          'note': null,
          'commentaire': null,
        });

        
        final newParcoursSuiviDoc = await newParcoursSuiviRef.get();
        parcoursSuivi = ParcoursSuivi.fromSnapshot(newParcoursSuiviDoc);

        
        for (var i = 0; i < parcours.etapes.length; i++) {
          final etape = parcours.etapes[i];
          final status =
              i == 0 ? EtapeSuivieStatus.en_cours : EtapeSuivieStatus.a_faire;

          
          String iconType = 'place';
          if (etape.icon == Icons.restaurant)
            iconType = 'restaurant';
          else if (etape.icon == Icons.beach_access)
            iconType = 'beach_access';
          else if (etape.icon == Icons.icecream)
            iconType = 'icecream';
          else if (etape.icon == Icons.museum)
            iconType = 'museum';
          else if (etape.icon == Icons.fastfood)
            iconType = 'fastfood';
          else if (etape.icon == Icons.music_note)
            iconType = 'music_note';
          else if (etape.icon == Icons.coffee)
            iconType = 'coffee';
          else if (etape.icon == Icons.shopping_bag)
            iconType = 'shopping_bag';
          else if (etape.icon == Icons.local_bar)
            iconType = 'local_bar';
          else if (etape.icon == Icons.fitness_center)
            iconType = 'fitness_center';
          else if (etape.icon == Icons.park)
            iconType = 'park';
          else if (etape.icon == Icons.movie) iconType = 'movie';

          await _etapesSuiviesCollection.add({
            'parcoursId': parcours.id,
            'parcoursEtapeId': etape.id,
            'parcoursSuiviId': parcoursSuivi.id,
            'userId': currentUser.uid,
            'dateArrivee': null,
            'dateCompletion': null,
            'rating': null,
            'commentaire': null,
            'status': status.toString().split('.').last,
            'medias': [],
            'ordre': i,
            
            'titre': etape.titre,
            'description': etape.description,
            'lieu': etape.lieu,
            'adresse': etape.adresse,
            'latitude': etape.latitude,
            'longitude': etape.longitude,
            'prix': etape.prix,
            'heure': etape.heure,
            'imageUrl': etape.imageUrl,
            'tags': etape.tags,
            'iconType': iconType,
          });
        }
      }

      return parcoursSuivi;
    } catch (e) {
      print('Erreur lors du démarrage du parcours: $e');
      return null;
    }
  }

  Future<bool> toggleParcoursPublicStatus(
      String parcoursSuiviId, bool isPublic) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) return false;

      
      final parcoursSuiviDoc =
          await _parcoursSuivisCollection.doc(parcoursSuiviId).get();
      if (!parcoursSuiviDoc.exists) return false;

      final parcoursSuiviData = parcoursSuiviDoc.data() as Map<String, dynamic>;
      if (parcoursSuiviData['userId'] != currentUser.uid) {
        
        return false;
      }

      
      await _parcoursSuivisCollection.doc(parcoursSuiviId).update({
        'isPublic': isPublic,
      });

      return true;
    } catch (e) {
      print('Erreur lors de la modification du statut public: $e');
      return false;
    }
  }

  Future<bool> marquerArriveeEtape(
      String parcoursSuiviId, String etapeId) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) return false;

      final query = await _etapesSuiviesCollection
          .where('parcoursSuiviId', isEqualTo: parcoursSuiviId)
          .where('parcoursEtapeId', isEqualTo: etapeId)
          .where('userId', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return false;

      await _etapesSuiviesCollection.doc(query.docs.first.id).update({
        'dateArrivee': FieldValue.serverTimestamp(),
        'status': EtapeSuivieStatus.en_cours.toString().split('.').last,
      });

      return true;
    } catch (e) {
      print('Erreur lors du marquage d\'arrivée à l\'étape: $e');
      return false;
    }
  }

  Future<String?> ajouterMedia(
    String etapeSuivieId,
    File file,
    String type,
  ) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) return null;

      final etapeSuivieDoc =
          await _etapesSuiviesCollection.doc(etapeSuivieId).get();
      if (!etapeSuivieDoc.exists) return null;

      final etapeSuivie = EtapeSuivie.fromSnapshot(etapeSuivieDoc);

      final String fileExtension = path.extension(file.path);
      final String fileName = '${Uuid().v4()}$fileExtension';

      final String storagePath =
          'parcours/${etapeSuivie.parcoursId}/etapes/${etapeSuivie.parcoursEtapeId}/medias/$fileName';

      final TaskSnapshot uploadTask =
          await _storage.ref(storagePath).putFile(file);
      final String downloadUrl = await uploadTask.ref.getDownloadURL();

      final Media newMedia = Media(
        type: type,
        url: downloadUrl,
        timestamp: DateTime.now(),
      );

      await _etapesSuiviesCollection.doc(etapeSuivieId).update({
        'medias': FieldValue.arrayUnion([newMedia.toMap()])
      });

      return downloadUrl;
    } catch (e) {
      print('Erreur lors de l\'ajout du média: $e');
      return null;
    }
  }

  Future<bool> ajouterNote(String etapeSuivieId, String texte) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) return false;

      final Media noteMedia = Media(
        type: 'note',
        url: texte,
        timestamp: DateTime.now(),
      );

      await _etapesSuiviesCollection.doc(etapeSuivieId).update({
        'medias': FieldValue.arrayUnion([noteMedia.toMap()])
      });

      return true;
    } catch (e) {
      print('Erreur lors de l\'ajout de la note: $e');
      return false;
    }
  }

  Future<bool> completerEtape(String parcoursSuiviId, String etapeSuivieId,
      double rating, String commentaire) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) return false;

      await _etapesSuiviesCollection.doc(etapeSuivieId).update({
        'dateCompletion': FieldValue.serverTimestamp(),
        'rating': rating,
        'commentaire': commentaire,
        'status': EtapeSuivieStatus.completee.toString().split('.').last,
      });

      final etapeSuivieDoc =
          await _etapesSuiviesCollection.doc(etapeSuivieId).get();
      final etapeSuivie = EtapeSuivie.fromSnapshot(etapeSuivieDoc);

      await _parcoursSuivisCollection.doc(parcoursSuiviId).update({
        'etapesCompletees': FieldValue.arrayUnion([etapeSuivie.parcoursEtapeId])
      });

      await _marquerProchainEtape(parcoursSuiviId, etapeSuivie.ordre);

      return true;
    } catch (e) {
      print('Erreur lors de la complétion de l\'étape: $e');
      return false;
    }
  }

  Future<bool> _marquerProchainEtape(
      String parcoursSuiviId, int etapeOrdreActuel) async {
    try {
      final querySnapshot = await _etapesSuiviesCollection
          .where('parcoursSuiviId', isEqualTo: parcoursSuiviId)
          .where('ordre', isEqualTo: etapeOrdreActuel + 1)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await _etapesSuiviesCollection.doc(querySnapshot.docs.first.id).update({
          'status': EtapeSuivieStatus.en_cours.toString().split('.').last,
        });
        return true;
      }

      final toutesEtapesQuery = await _etapesSuiviesCollection
          .where('parcoursSuiviId', isEqualTo: parcoursSuiviId)
          .get();

      final toutesEtapes = toutesEtapesQuery.docs
          .map((doc) => EtapeSuivie.fromSnapshot(doc))
          .toList();

      final toutesCompletees = toutesEtapes.every((etape) =>
          etape.status == EtapeSuivieStatus.completee ||
          etape.status == EtapeSuivieStatus.ignoree);

      if (toutesCompletees) {
        await _parcoursSuivisCollection.doc(parcoursSuiviId).update({
          'status': ParcoursSuiviStatus.termine.toString().split('.').last,
          'dateFin': FieldValue.serverTimestamp(),
        });
      }

      return true;
    } catch (e) {
      print('Erreur lors du marquage de la prochaine étape: $e');
      return false;
    }
  }

  Future<bool> terminerParcours(
      String parcoursSuiviId, double note, String commentaire) async {
    try {
      await _parcoursSuivisCollection.doc(parcoursSuiviId).update({
        'note': note,
        'commentaire': commentaire,
        'status': ParcoursSuiviStatus.termine.toString().split('.').last,
        'dateFin': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('Erreur lors de la finalisation du parcours: $e');
      return false;
    }
  }

  Future<List<EtapeSuivie>> getEtapesSuivies(String parcoursSuiviId) async {
    try {
      final querySnapshot = await _etapesSuiviesCollection
          .where('parcoursSuiviId', isEqualTo: parcoursSuiviId)
          .orderBy('ordre')
          .get();

      return querySnapshot.docs
          .map((doc) => EtapeSuivie.fromSnapshot(doc))
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des étapes suivies: $e');
      return [];
    }
  }

  Future<ParcoursSuivi?> getParcoursSuivi(String parcoursSuiviId) async {
    try {
      final doc = await _parcoursSuivisCollection.doc(parcoursSuiviId).get();
      if (!doc.exists) return null;

      return ParcoursSuivi.fromSnapshot(doc);
    } catch (e) {
      print('Erreur lors de la récupération du parcours suivi: $e');
      return null;
    }
  }

  Future<List<ParcoursSuivi>> getHistoriqueParcours() async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) return [];

      final querySnapshot = await _parcoursSuivisCollection
          .where('userId', isEqualTo: currentUser.uid)
          .orderBy('dateDebut', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => ParcoursSuivi.fromSnapshot(doc))
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération de l\'historique des parcours: $e');
      return [];
    }
  }
}

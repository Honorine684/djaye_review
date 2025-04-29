import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';

class SavedParcoursService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  Future<String?> saveParcours(Parcours parcours) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }
      
      // Convertion les étapes en format JSON
      final List<Map<String, dynamic>> etapes = parcours.etapes.map((etape) {
        return {
          'id': etape.id,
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
        };
      }).toList();
      
      // Données du parcours à sauvegarder
      final parcoursData = {
        'titre': parcours.titre,
        'description': parcours.description,
        'budgetTotal': parcours.budgetTotal,
        'etapes': etapes,
        'moodTag': parcours.moodTag,
        'moodColor': parcours.moodColor?.value,
        'createdAt': DateTime.now().toIso8601String(),
        'userId': currentUser.uid,
      };
      
      String docId;
      if (parcours.id.startsWith('saved-')) {
        docId = parcours.id;
        await _firestore.collection('saved_parcours').doc(docId).update(parcoursData);
      } else {
        docId = 'saved-${DateTime.now().millisecondsSinceEpoch}';
        await _firestore.collection('saved_parcours').doc(docId).set(parcoursData);
      }
      
      return docId;
    } catch (e) {
      print('Erreur lors de la sauvegarde du parcours: $e');
      return null;
    }
  }
  
  Future<List<Parcours>> getUserParcours() async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }
      
      final querySnapshot = await _firestore
          .collection('saved_parcours')
          .where('userId', isEqualTo: currentUser.uid)
          .orderBy('createdAt', descending: true)
          .get();
      
      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        
        final List<ParcoursEtape> etapes = (data['etapes'] as List)
            .map((etapeData) => ParcoursEtape(
                  id: etapeData['id'],
                  titre: etapeData['titre'],
                  description: etapeData['description'],
                  lieu: etapeData['lieu'],
                  adresse: etapeData['adresse'],
                  latitude: etapeData['latitude'],
                  longitude: etapeData['longitude'],
                  prix: etapeData['prix'],
                  heure: etapeData['heure'],
                  imageUrl: etapeData['imageUrl'],
                  tags: List<String>.from(etapeData['tags'] ?? []),
                  icon: _getIconForTag(etapeData['tags'] != null && 
                        (etapeData['tags'] as List).isNotEmpty 
                        ? (etapeData['tags'] as List).first.toString() 
                        : null),
                ))
            .toList();
        
        Color? moodColor;
        if (data['moodColor'] != null) {
          moodColor = Color(data['moodColor']);
        }
        
        return Parcours(
          id: doc.id,
          titre: data['titre'],
          description: data['description'],
          budgetTotal: data['budgetTotal'],
          createdAt: data['createdAt'],
          etapes: etapes,
          moodTag: data['moodTag'],
          moodColor: moodColor,
        );
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des parcours: $e');
      return [];
    }
  }
  
  Future<bool> deleteParcours(String parcoursId) async {
    try {
      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }
      
      final docSnapshot = await _firestore.collection('saved_parcours').doc(parcoursId).get();
      if (!docSnapshot.exists) {
        return false;
      }
      
      final data = docSnapshot.data();
      if (data?['userId'] != currentUser.uid) {
        return false; // Le parcours n'appartient pas à l'utilisateur
      }
      
      await _firestore.collection('saved_parcours').doc(parcoursId).delete();
      return true;
    } catch (e) {
      print('Erreur lors de la suppression du parcours: $e');
      return false;
    }
  }
  
  // Obtenir une icône basée sur un tag
  IconData? _getIconForTag(String? tag) {
    if (tag == null) return Icons.place;
    
    switch (tag.toLowerCase()) {
      case 'restaurant':
      case 'brunch':
      case 'dîner':
        return Icons.restaurant;
      case 'plage':
        return Icons.beach_access;
      case 'dessert':
      case 'glacerie':
      case 'pâtisserie':
        return Icons.icecream;
      case 'art':
      case 'culture':
      case 'exposition':
      case 'musée':
        return Icons.museum;
      case 'street-food':
      case 'local':
      case 'food':
        return Icons.fastfood;
      case 'concert':
      case 'musique':
        return Icons.music_note;
      case 'café':
        return Icons.coffee;
      case 'shopping':
      case 'boutique':
        return Icons.shopping_bag;
      case 'bar':
      case 'lounge':
        return Icons.local_bar;
      case 'sport':
      case 'fitness':
        return Icons.fitness_center;
      case 'nature':
      case 'parc':
        return Icons.park;
      case 'cinéma':
      case 'film':
        return Icons.movie;
      default:
        return Icons.place;
    }
  }
}
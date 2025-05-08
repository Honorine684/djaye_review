import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum ParcoursSuiviStatus { en_cours, termine, abandonne }
enum EtapeSuivieStatus { a_faire, en_cours, completee, ignoree }

class Media {
  final String type; // "image", "video" ou "note"
  final String url;
  final DateTime timestamp;

  Media({
    required this.type,
    required this.url,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'url': url,
      'timestamp': timestamp,
    };
  }

  factory Media.fromMap(Map<String, dynamic> map) {
    return Media(
      type: map['type'],
      url: map['url'],
      timestamp: map['timestamp'].toDate(),
    );
  }
}

class ParcoursSuivi {
  final String id;
  final String parcoursId;
  final String userId;
  final DateTime dateDebut;
  final DateTime? dateFin;
  final List<String> etapesCompletees;
  final ParcoursSuiviStatus status;
  final double? note;
  final String? commentaire;
  final bool isPublic; // Nouveau champ

  ParcoursSuivi({
    required this.id,
    required this.parcoursId,
    required this.userId,
    required this.dateDebut,
    this.dateFin,
    required this.etapesCompletees,
    required this.status,
    this.note,
    this.commentaire,
    this.isPublic = false, 
  });

  Map<String, dynamic> toMap() {
    return {
      'parcoursId': parcoursId,
      'userId': userId,
      'dateDebut': dateDebut,
      'dateFin': dateFin,
      'etapesCompletees': etapesCompletees,
      'status': status.toString().split('.').last,
      'note': note,
      'commentaire': commentaire,
      'isPublic': isPublic,
    };
  }

  factory ParcoursSuivi.fromSnapshot(DocumentSnapshot snapshot) {
    final data = snapshot.data() as Map<String, dynamic>;
    
    return ParcoursSuivi(
      id: snapshot.id,
      parcoursId: data['parcoursId'],
      userId: data['userId'],
      dateDebut: (data['dateDebut'] as Timestamp).toDate(),
      dateFin: data['dateFin'] != null ? (data['dateFin'] as Timestamp).toDate() : null,
      etapesCompletees: List<String>.from(data['etapesCompletees'] ?? []),
      status: ParcoursSuiviStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => ParcoursSuiviStatus.en_cours,
      ),
      note: data['note']?.toDouble(),
      commentaire: data['commentaire'],
      isPublic: data['isPublic'] ?? false,
    );
  }
}

class EtapeSuivie {
  final String id;
  final String parcoursId;
  final String parcoursEtapeId;
  final String parcoursSuiviId;
  final String userId;
  final DateTime? dateArrivee;
  final DateTime? dateCompletion;
  final double? rating;
  final String? commentaire;
  final EtapeSuivieStatus status;
  final List<Media> medias;
  final int ordre; 

  final String titre;
  final String description;
  final String lieu;
  final String adresse;
  final double latitude;
  final double longitude;
  final double prix;
  final String heure;
  final String imageUrl;
  final List<String> tags;
  final String iconType;

  EtapeSuivie({
     required this.id,
    required this.parcoursId,
    required this.parcoursEtapeId,
    required this.parcoursSuiviId,
    required this.userId,
    this.dateArrivee,
    this.dateCompletion,
    this.rating,
    this.commentaire,
    required this.status,
    required this.medias,
    required this.ordre,
    required this.titre,
    required this.description,
    required this.lieu,
    required this.adresse,
    required this.latitude,
    required this.longitude,
    required this.prix,
    required this.heure,
    required this.imageUrl,
    required this.tags,
    required this.iconType,
  });

  Map<String, dynamic> toMap() {
    return {
      'parcoursId': parcoursId,
      'parcoursEtapeId': parcoursEtapeId,
      'parcoursSuiviId': parcoursSuiviId,
      'userId': userId,
      'dateArrivee': dateArrivee,
      'dateCompletion': dateCompletion,
      'rating': rating,
      'commentaire': commentaire,
      'status': status.toString().split('.').last,
      'medias': medias.map((m) => m.toMap()).toList(),
      'ordre': ordre,
      'titre': titre,
      'description': description,
      'lieu': lieu,
      'adresse': adresse,
      'latitude': latitude,
      'longitude': longitude,
      'prix': prix,
      'heure': heure,
      'imageUrl': imageUrl,
      'tags': tags,
      'iconType': iconType,
    };
  }

   factory EtapeSuivie.fromSnapshot(DocumentSnapshot snapshot) {
    final data = snapshot.data() as Map<String, dynamic>;
    
    return EtapeSuivie(
      id: snapshot.id,
      parcoursId: data['parcoursId'],
      parcoursEtapeId: data['parcoursEtapeId'],
      parcoursSuiviId: data['parcoursSuiviId'],
      userId: data['userId'],
      dateArrivee: data['dateArrivee'] != null ? (data['dateArrivee'] as Timestamp).toDate() : null,
      dateCompletion: data['dateCompletion'] != null ? (data['dateCompletion'] as Timestamp).toDate() : null,
      rating: data['rating']?.toDouble(),
      commentaire: data['commentaire'],
      status: EtapeSuivieStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => EtapeSuivieStatus.a_faire,
      ),
      medias: data['medias'] != null 
        ? (data['medias'] as List).map((m) => Media.fromMap(m)).toList() 
        : [],
      ordre: data['ordre'] ?? 0,
      titre: data['titre'] ?? '',
      description: data['description'] ?? '',
      lieu: data['lieu'] ?? '',
      adresse: data['adresse'] ?? '',
      latitude: (data['latitude'] ?? 0).toDouble(),
      longitude: (data['longitude'] ?? 0).toDouble(),
      prix: (data['prix'] ?? 0).toDouble(),
      heure: data['heure'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      tags: data['tags'] != null ? List<String>.from(data['tags']) : [],
      iconType: data['iconType'] ?? 'place',
    );
  }
  
  IconData get icon {
    switch (iconType) {
      case 'restaurant': return Icons.restaurant;
      case 'beach_access': return Icons.beach_access;
      case 'icecream': return Icons.icecream;
      case 'museum': return Icons.museum;
      case 'fastfood': return Icons.fastfood;
      case 'music_note': return Icons.music_note;
      case 'coffee': return Icons.coffee;
      case 'shopping_bag': return Icons.shopping_bag;
      case 'local_bar': return Icons.local_bar;
      case 'fitness_center': return Icons.fitness_center;
      case 'park': return Icons.park;
      case 'movie': return Icons.movie;
      default: return Icons.place;
    }
  }
}
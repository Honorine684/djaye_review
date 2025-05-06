import 'package:cloud_firestore/cloud_firestore.dart';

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
    );
  }
}
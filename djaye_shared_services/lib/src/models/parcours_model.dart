import 'package:flutter/material.dart';

class ParcoursEtape {
  final String id;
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
  final IconData? icon;
  
  ParcoursEtape({
    required this.id,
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
    this.icon,
  });
}

class Parcours {
  final String id;
  final String titre;
  final String description;
  final double budgetTotal;
  final String createdAt;
  final List<ParcoursEtape> etapes;
  final String? moodTag;
  final Color? moodColor;
  
  Parcours({
    required this.id,
    required this.titre,
    required this.description,
    required this.budgetTotal,
    required this.createdAt,
    required this.etapes,
    this.moodTag,
    this.moodColor,
  });
  
  // Méthode pour calculer le budget total du parcours
  double get calculBudgetTotal => 
      etapes.fold(0, (sum, etape) => sum + etape.prix);
      
  // Méthode pour calculer la durée totale
  String get dureeEstimee {
    if (etapes.isEmpty) return "0h";
    // Simplement estimation basée sur le nombre d'étapes
    int heures = (etapes.length * 1.5).round();
    return "${heures}h";
  }
}
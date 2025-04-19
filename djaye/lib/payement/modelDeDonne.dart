// models/itinerary_place.dart
import 'package:flutter/material.dart';

// Modèle représentant un lieu dans le parcours DJAYE
class ItineraryPlace {
  final String name;     // Nom du lieu
  final String type;     // Type (plage, cinéma, restaurant, etc.)
  final IconData icon;   // Icône représentative
  final double price;    // Prix en FCFA
  final String time;     // Créneau horaire
  
  const ItineraryPlace({
    required this.name,
    required this.type,
    required this.icon,
    required this.price,
    required this.time,
  });
}
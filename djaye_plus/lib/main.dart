
import 'package:djaye_plus/Produits/galerie_photos_page.dart';
import 'package:djaye_plus/Produits/produits_page.dart';
import 'package:djaye_plus/pages/dashboard_page.dart';
import 'package:djaye_plus/welcome_page.dart';
import 'package:flutter/material.dart';
import 'package:djaye_plus/onboarding_page.dart';
import 'package:djaye_plus/connexion/login_page.dart';
import 'package:djaye_plus/nav_bar.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Djaye_plus',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
     
      home: const MainScreen (),
      // Ajouter les routes nommées
      routes: {
        '/login': (context) => const LoginPage(), 
        '/onboarding': (context) => const OnboardingPage(), 
      },
    );
  }
}
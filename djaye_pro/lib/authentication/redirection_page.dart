import 'package:djaye_pro/authentication/login_page.dart';
import 'package:djaye_pro/components/loading_screen.dart';
import 'package:djaye_pro/widgets/nav_bar.dart';
import 'package:djaye_pro/components/onboarding_page.dart';
import 'package:djaye_pro/components/welcome_page.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Redirectionpage extends StatefulWidget {
  const Redirectionpage({super.key});

  @override
  State<Redirectionpage> createState() => _RedirectionpageState();
}

class _RedirectionpageState extends State<Redirectionpage> {
  bool _minDelayElapsed = false;
  bool? _showOnboarding;
  bool _initialChecksComplete = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Charger les préférences et vérifier l'état en parallèle
    final prefs = await SharedPreferences.getInstance();
    final isFirstLaunch = prefs.getBool('first_launch') ?? true;
    
    // Attendre le délai minimum ET la vérification de l'état d'authentification
    await Future.wait([
      Future.delayed(const Duration(seconds: 3)),
      Auth().authStateChange.first, // Attendre le premier événement du stream
    ]);

    if (mounted) {
      setState(() {
        _showOnboarding = isFirstLaunch;
        _minDelayElapsed = true;
        _initialChecksComplete = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_minDelayElapsed) {
      return const WelcomePage();
    }

    if (!_initialChecksComplete) {
      return const LoadingScreen();
    }

    return StreamBuilder(
      stream: Auth().authStateChange,
      builder: (context, snapshot) {
        // Toujours montrer le loading pendant la vérification
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        // Logique de redirection
        if (_showOnboarding == true) {
          return OnboardingPage(
            onCompleted: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('first_launch', false);
              if (mounted) {
                setState(() => _showOnboarding = false);
              }
            },
          );
        } else if (snapshot.hasData) {
          return const MainScreen();
        } else {
          return const ConnexionPage();
        }
      },
    );
  }
}
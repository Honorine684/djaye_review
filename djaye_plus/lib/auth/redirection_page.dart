import 'package:djaye_plus/auth/connexion.dart';
import 'package:djaye_plus/components/loading_screen.dart';
import 'package:djaye_plus/components/onboarding.dart';
import 'package:djaye_plus/components/splah_screen.dart';
import 'package:djaye_plus/main.dart';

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
  bool _authChecked = false;
  bool _showOnboarding = true;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final prefs = await SharedPreferences.getInstance();
    _showOnboarding = prefs.getBool('first_launch') ?? true;

    await Future.delayed(const Duration(seconds: 3));
    
    if (mounted) {
      setState(() => _minDelayElapsed = true);
    }
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('first_launch', false);
    if (mounted) {
      setState(() => _showOnboarding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_minDelayElapsed) {
      return const SplashScreen();
    }

    return StreamBuilder(
      stream: Auth().authStateChange,
      builder: (context, snapshot) {
        if (!_authChecked && snapshot.connectionState != ConnectionState.waiting) {// import 'package:djaye_shared_services/djaye_shared_services.dart';

          _authChecked = true;
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }
        else if (_showOnboarding) {
          return OnboardingScreen(
            onCompleted: _completeOnboarding,
            onSkip: _completeOnboarding,
          );
        }
        else if (snapshot.hasData) {
          return const MainApp();
        }
        else {
          return const ConnexionPage();
        }
      },
    );
  }
}
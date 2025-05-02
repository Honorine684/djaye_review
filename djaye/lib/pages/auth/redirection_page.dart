import 'package:djaye/pages/auth/connexion.dart';
import 'package:djaye/pages/splash/splash_screen.dart';
import 'package:djaye/services/location/location_service.dart';
import 'package:djaye/widgets/onbording/onbording_page.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:djaye/main.dart';

class RedirectionPage extends StatefulWidget {
  const RedirectionPage({super.key});

  @override
  State<RedirectionPage> createState() => _RedirectionPageState();
}

class _RedirectionPageState extends State<RedirectionPage> {
  bool _minDelayElapsed = false;
  bool _authChecked = false;
  bool _showOnboarding = true;
    bool _permissionsChecked = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final prefs = await SharedPreferences.getInstance();
    _showOnboarding = prefs.getBool('first_launch') ?? true;

    // Demander les permissions de localisation pendant le splash screen
    await LocationService.checkLocationPermission();
    _permissionsChecked = true;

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
        if (!_authChecked && snapshot.connectionState != ConnectionState.waiting) {
          _authChecked = true;
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        else if (_showOnboarding) {
          return Onboardingpage(
            onCompleted: () {
              _completeOnboarding();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const Connexion()),
              );
            },
            onSkip: () {
              _completeOnboarding();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const Connexion()),
              );
            },
          );
        } 
        else if (snapshot.hasData) {
          return const MoodCheckWrapper();
        }
        else {
          return const Connexion();
        }
      },
    );
  }
}
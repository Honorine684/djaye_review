import 'package:djaye/pages/auth/connexion.dart';
import 'package:djaye/pages/splash/splash_screen.dart';
import 'package:djaye/services/location/location_service.dart';
import 'package:djaye/widgets/onbording/onbording_page.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:djaye/main.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RedirectionPage extends StatefulWidget {
  const RedirectionPage({super.key});

  @override
  State<RedirectionPage> createState() => _RedirectionPageState();
}

class _RedirectionPageState extends State<RedirectionPage> {
  bool _minDelayElapsed = false;
  bool _authChecked = false;
  bool _showOnboarding = true;
  bool _roleChecked = false;
  bool _isClient = false;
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

  Future<void> _checkUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      if (doc.exists && doc.data()?['role'] == 'client') {
        if (mounted) {
          setState(() {
            _isClient = true;
            _roleChecked = true;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isClient = false;
            _roleChecked = true;
          });
        }
        await Auth().logout();
      }
    } else {
      if (mounted) {
        setState(() => _roleChecked = true);
      }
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
          _checkUserRole(); 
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
          if (!_roleChecked) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }
          
          if (_isClient) {
            return const MoodCheckWrapper();
          } else {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Vous devez avoir un compte client pour accéder à l'application"),
                  duration: Duration(seconds: 3),
                ),
              );
            });
            return const Connexion();
          }
        }
        else {
          return const Connexion();
        }
      },
    );
  }
}
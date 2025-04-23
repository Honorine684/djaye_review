import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/auth/connexion.dart';
import 'package:djaye_plus/components/loading_screen.dart';
import 'package:djaye_plus/components/onboarding.dart';
import 'package:djaye_plus/components/splah_screen.dart';
import 'package:djaye_plus/widgets/navbar.dart';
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
  bool _hasCheckedRole = false;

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
        if (!_authChecked && snapshot.connectionState != ConnectionState.waiting) {
          _authChecked = true;
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        } else if (_showOnboarding) {
          return OnboardingScreen(
            onCompleted: _completeOnboarding,
            onSkip: _completeOnboarding,
          );
        } else if (snapshot.hasData) {
          final user = Auth().currentUser;
          if (user != null) {
            return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingScreen();
                }

                if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                  Auth().logout();
                  return const ConnexionPage();
                }

                final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                final role = userData['role'] as String?;

                if (role == 'admin') {
                  return const MainScreen();
                } else {
                  if (!_hasCheckedRole) {
  _hasCheckedRole = true;
  Future.microtask(() async {
    await Auth().logout();
    Future.delayed(Duration.zero, () {
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Accès réservé aux administrateurs'),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  });
}
                  return const ConnexionPage();
                }
              },
            );
          } else {
            return const ConnexionPage();
          }
        } else {
          return const ConnexionPage();
        }
      },
    );
  }
}

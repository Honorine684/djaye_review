import 'package:djaye_pro/authentication/login_page.dart';
import 'package:djaye_pro/components/loading_screen.dart';
import 'package:djaye_pro/widgets/nav_bar.dart';
import 'package:djaye_pro/components/onboarding_page.dart';
import 'package:djaye_pro/components/welcome_page.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Redirectionpage extends StatefulWidget {
  const Redirectionpage({super.key});

  @override
  State<Redirectionpage> createState() => _RedirectionpageState();
}

class _RedirectionpageState extends State<Redirectionpage> {
  bool _minDelayElapsed = false;
  bool? _showOnboarding;
  bool _initialChecksComplete = false;
  bool _hasCheckedRole = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstLaunch = prefs.getBool('first_launch') ?? true;

    await Future.wait([
      Future.delayed(const Duration(seconds: 3)),
      Auth().authStateChange.first,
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
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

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

                if (role == 'partenaire') {
                  return const MainScreen();
                } else {
                  if (!_hasCheckedRole) {
                    _hasCheckedRole = true;

                    Auth().logout();

                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Accès réservé aux partenaires'),
                          backgroundColor: Colors.red,
                        ),
                      );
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
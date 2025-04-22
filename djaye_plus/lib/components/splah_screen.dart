import 'package:flutter/material.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.9, end: 1.0),
              duration: const Duration(seconds: 1),
              curve: Curves.easeInOutSine,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: child,
                );
              },
              child: Image.asset(
                'assets/images/logo.jpeg',
                width: 120,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Djaye Pro',
              style: TextStyle(
                fontSize: 24,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
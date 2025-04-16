import 'dart:ui';
import 'package:flutter/material.dart';

class GlassmorphicContainer extends StatelessWidget {
  final double width;
  final double height;
  final Widget child;
  final double borderRadius;
  final double blur;
  final double border;
  final Color borderColor;
  final Color shadowColor;
  final Alignment begin;
  final Alignment end;
  final List<Color> colors;

  const GlassmorphicContainer({
    Key? key,
    required this.width,
    required this.height,
    required this.child,
    this.borderRadius = 20,
    this.blur = 10,
    this.border = 1.5,
    this.borderColor = Colors.white30,
    this.shadowColor = Colors.black12,
    this.begin = Alignment.topLeft,
    this.end = Alignment.bottomRight,
    this.colors = const [Colors.white24, Colors.white10],
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blur,
            sigmaY: blur,
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: begin,
                end: end,
                colors: colors,
              ),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                width: border,
                color: borderColor,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// Exemple d'utilisation avec un design futuriste
class FuturisticDesignPage extends StatelessWidget {
  const FuturisticDesignPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0B132B),
              Color(0xFF1C2541),
              Color(0xFF3A506B),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Cercles décoratifs pour l'effet futuriste
              Positioned(
                top: -100,
                left: -100,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF5BC0BE).withOpacity(0.3),
                  ),
                ),
              ),
              Positioned(
                bottom: -80,
                right: -50,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF6FFFE9).withOpacity(0.2),
                  ),
                ),
              ),
              // Contenu principal
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Carte de profil en glassmorphisme
                    GlassmorphicContainer(
                      width: 350,
                      height: 180,
                      borderRadius: 24,
                      blur: 15,
                      border: 2,
                      borderColor: Colors.white.withOpacity(0.2),
                      colors: [
                        Colors.white.withOpacity(0.15),
                        Colors.white.withOpacity(0.05),
                      ],
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 35,
                            backgroundImage: NetworkImage(
                                'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?q=80&w=1480&auto=format&fit=crop'),
                          ),
                          SizedBox(height: 15),
                          Text(
                            'Jean Dupont',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Développeur Flutter',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 30),
                    // Menu en glassmorphisme
                    GlassmorphicContainer(
                      width: 350,
                      height: 300,
                      borderRadius: 24,
                      blur: 15,
                      colors: [
                        Colors.white.withOpacity(0.15),
                        Colors.white.withOpacity(0.05),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Menu',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 20),
                            _buildMenuOption(Icons.dashboard_outlined, 'Dashboard'),
                            _buildMenuOption(Icons.notifications_outlined, 'Notifications'),
                            _buildMenuOption(Icons.settings_outlined, 'Paramètres'),
                            _buildMenuOption(Icons.help_outline, 'Aide'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Bouton flottant futuriste
              Positioned(
                bottom: 30,
                right: 30,
                child: GlassmorphicContainer(
                  width: 60,
                  height: 60,
                  borderRadius: 30,
                  blur: 10,
                  colors: [
                    Color(0xFF5BC0BE).withOpacity(0.5),
                    Color(0xFF6FFFE9).withOpacity(0.2),
                  ],
                  child: Icon(
                    Icons.add,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuOption(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
          ),
          SizedBox(width: 15),
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
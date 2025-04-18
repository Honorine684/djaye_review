import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'dart:ui';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onCompleted;
  final VoidCallback onSkip;
  
  const OnboardingScreen({
    super.key,
    required this.onCompleted,
    required this.onSkip,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  int _currentPage = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'title': 'Gestion des Lieux',
      'description': 'Ajoutez, modifiez ou supprimez facilement vos restaurants, bars et autres lieux avec des fiches détaillées incluant menus, prix et horaires.',
      'icon': Icons.place_outlined,
      'color': const Color(0xFF4E5DE1),
      'image': 'assets/images/lieu.webp',
      'gradient': [const Color(0xFF4E5DE1), const Color(0xFF6F7ED6)],
    },
    {
      'title': 'Événements',
      'description': 'Organisez et gérez tous vos événements - concerts, expositions, spectacles - avec toutes les informations nécessaires pour attirer votre public.',
      'icon': Icons.event_note_rounded,
      'color': const Color(0xFF8C54D0),
      'image': 'assets/images/event.jpg',
      'gradient': [const Color(0xFF8C54D0), const Color(0xFFAC74E8)],
    },
    {
      'title': 'Partenariats',
      'description': 'Marquez vos lieux préférés comme partenaires et bénéficiez d\'avantages exclusifs et d\'une visibilité accrue.',
      'icon': Icons.handshake_outlined,
      'color': const Color(0xFFEA7145),
      'image': 'assets/images/partner.jpg',
      'gradient': [const Color(0xFFEA7145), const Color(0xFFF5915A)],
    },
 
    {
      'title': 'Statistiques',
      'description': 'Analysez les tendances et performances avec des statistiques détaillées sur vos lieux les plus consultés et populaires.',
      'icon': Icons.analytics_outlined,
      'color': const Color(0xFF4CAF50),
      'image': 'assets/images/stats.jpg',
      'gradient': [const Color(0xFF4CAF50), const Color(0xFF81C784)],
    }
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
      _animationController.reset();
      _animationController.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Fond dégradé animé qui change avec les pages
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _pages[_currentPage]['gradient'],
              ),
            ),
          ),
          
          // Overlay semi-transparent pour améliorer la lisibilité
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                color: Colors.black.withOpacity(0.2),
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                // Bouton Passer en haut à droite
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 20, right: 20),
                    child: _currentPage < _pages.length - 1
                      ? TextButton(
                          onPressed: widget.onSkip,
                          child: const Text(
                            'Passer',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                  ),
                ),
                
                // PageView pour le contenu principal
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pages.length,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, index) {
                      final page = _pages[index];
                      return _buildOnboardingPage(page);
                    },
                  ),
                ),
                
                // Indicateur de page et boutons de navigation
                Padding(
                  padding: const EdgeInsets.only(bottom: 50),
                  child: Column(
                    children: [
                      // Indicateur de page
                      SmoothPageIndicator(
                        controller: _pageController,
                        count: _pages.length,
                        effect: WormEffect(
                          activeDotColor: Colors.white,
                          dotColor: Colors.white.withOpacity(0.4),
                          dotHeight: 10,
                          dotWidth: 10,
                          spacing: 12,
                        ),
                      ),
                      
                      const SizedBox(height: 40),
                      
                      // Bouton de navigation
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: _currentPage == _pages.length - 1
                          ? _buildButton(
                              text: 'Commencer',
                              onPressed: widget.onCompleted,
                              isLastPage: true,
                            )
                          : _buildButton(
                              text: 'Suivant',
                              onPressed: () {
                                _pageController.nextPage(
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.easeInOut,
                                );
                              },
                              isLastPage: false,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnboardingPage(Map<String, dynamic> page) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Image avec effet d'ombre et de bordure
              Container(
                height: 220,
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 40),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    page['image'],
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              
              // Icône avec fond arrondi
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  page['icon'],
                  size: 40,
                  color: Colors.white,
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Titre
              Text(
                page['title'],
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                  shadows: [
                    Shadow(
                      offset: Offset(0, 2),
                      blurRadius: 4,
                      color: Color.fromRGBO(0, 0, 0, 0.25),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 16),
              
              // Description
              Text(
                page['description'],
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.9),
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButton({
    required String text,
    required VoidCallback onPressed,
    required bool isLastPage,
  }) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
        gradient: LinearGradient(
          colors: isLastPage
            ? [const Color(0xFFFFFFFF), const Color(0xFFF0F0F0)]
            : [Colors.white.withOpacity(0.3), Colors.white.withOpacity(0.1)],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onPressed,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    color: isLastPage ? _pages[_currentPage]['color'] : Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isLastPage ? Icons.celebration_outlined : Icons.arrow_forward_rounded,
                  color: isLastPage ? _pages[_currentPage]['color'] : Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
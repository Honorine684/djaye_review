import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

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

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'title': 'Gestion des Lieux',
      'description': 'CRUD complet pour restaurants, bars et autres lieux',
      'icon': Icons.location_on,
      'color': Colors.blue,
      'image': 'assets/images/lieu.webp',
    },
    {
      'title': 'Événements',
      'description': 'Organisez concerts, expos et spectacles',
      'icon': Icons.event,
      'color': Colors.purple,
      'image': 'assets/images/event.jpg',
    },
    {
      'title': 'Partenariats',
      'description': 'Marquez vos lieux préférés comme partenaires',
      'icon': Icons.star,
      'color': Colors.orange,
      'image': 'assets/images/partner.jpg',
    },
    {
      'title': 'Statistiques',
      'description': 'Suivez les tendances et performances',
      'icon': Icons.analytics,
      'color': Colors.green,
      'image': 'assets/images/stats.jpg',
    }
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final page = _pages[index];
              return _buildOnboardingPage(page);
            },
          ),

          // Indicateur de page
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: Center(
              child: SmoothPageIndicator(
                controller: _pageController,
                count: _pages.length,
                effect: const ExpandingDotsEffect(
                  activeDotColor: Colors.deepPurple,
                  dotColor: Colors.grey,
                  dotHeight: 8,
                  dotWidth: 8,
                  spacing: 8,
                ),
              ),
            ),
          ),

          // Boutons de navigation
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: _currentPage == _pages.length - 1
                ? ElevatedButton(
                    onPressed: widget.onCompleted,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: const Text(
                      'Commencer',
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: widget.onSkip,
                        child: const Text('Passer'),
                      ),
                      ElevatedButton(
                        onPressed: () => _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        ),
                        child: const Text('Suivant'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnboardingPage(Map<String, dynamic> page) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            page['image'],
            height: 200,
          ),
          const SizedBox(height: 40),
          Icon(
            page['icon'],
            size: 50,
            color: page['color'],
          ),
          const SizedBox(height: 20),
          Text(
            page['title'],
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Text(
            page['description'],
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
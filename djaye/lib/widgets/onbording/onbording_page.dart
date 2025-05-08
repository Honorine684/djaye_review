import 'package:flutter/material.dart';
import 'package:glass_kit/glass_kit.dart';

class Onboardingpage extends StatefulWidget {
  final VoidCallback onCompleted;
  final VoidCallback onSkip;

  const Onboardingpage({
    super.key,
    required this.onCompleted,
    required this.onSkip,
  });

  @override
  State<Onboardingpage> createState() => _OnboardingpageState();
}

class _OnboardingpageState extends State<Onboardingpage>
    with TickerProviderStateMixin {
  final PageController _controller = PageController();
  AnimationController? _moodController;
  AnimationController? _parcoursController;
  int _currentPage = 0;

  final List<Map<String, String>> onboardingData = [
    {
      'title': "Explore ton ambiance",
      'desc': "Trouve les meilleurs plans selon ton mood, ton temps et ton budget.",
    },
    {
      'title': "Choisis ton parcours",
      'desc': "Reçois un parcours personnalisé en un clic, prêt à être vécu.",
    },
    {
      'title': "Kiffe ta journée",
      'desc': "Réserve, partage et découvre sans prise de tête. DJAYE s'occupe du reste.",
    },
  ];

  @override
  void initState() {
    super.initState();
    _moodController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _parcoursController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _moodController?.dispose();
    _parcoursController?.dispose();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildAnimatedIllustration(int index) {
    switch (index) {
      case 0:
        return _moodController != null
            ? ScaleTransition(
                scale: Tween(begin: 1.0, end: 1.2).animate(
                  CurvedAnimation(parent: _moodController!, curve: Curves.easeInOut),
                ),
                child: Icon(Icons.explore, size: 100, color: Colors.purpleAccent.shade100),
              )
            : const SizedBox();
      case 1:
        return _parcoursController != null
            ? SizedBox(
                height: 100,
                child: AnimatedBuilder(
                  animation: _parcoursController!,
                  builder: (context, child) {
                    double progress = _parcoursController!.value;
                    return Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          width: 200,
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white30,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        Positioned(
                          left: 200 * progress,
                          child: const Icon(
                            Icons.location_on,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              )
            : const SizedBox();
      case 2:
        return const Icon(Icons.celebration, size: 100, color: Colors.pinkAccent);
      default:
        return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF6A0DAD), // Violet profond
              Color(0xFF9C27B0), // Violet magenta
              Color(0xFFD500F9), // Magenta électrique
            ],
            stops: [0.1, 0.5, 0.9],
          ),
        ),
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: onboardingData.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
                if (index == 1) {
                  _parcoursController?.forward(from: 0);
                }
              },
              itemBuilder: (context, index) {
                final data = onboardingData[index];
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: GlassContainer(
                      height: 500,
                      width: double.infinity,
                      blur: 15,
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.15),
                          Colors.white.withOpacity(0.05),
                        ],
                      ),
                      borderGradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.3),
                          Colors.purpleAccent.withOpacity(0.2),
                        ],
                      ),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildAnimatedIllustration(index),
                          const SizedBox(height: 20),
                          Text(
                            data['title']!,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            data['desc']!,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white70,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 30),
                          if (index == onboardingData.length - 1)
                            ElevatedButton(
                              onPressed: widget.onCompleted,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 40, vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text("C'est parti !",
                                  style: TextStyle(color: Colors.black)),
                            )
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            Positioned(
              top: 50,
              right: 20,
              child: TextButton(
                onPressed: widget.onSkip,
                child: const Text(
                  "Passer",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  onboardingData.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _currentPage == index
                          ? Colors.white
                          : Colors.white.withOpacity(0.5),
                    ),
                  ),
                ),
              ),
            ),
            if (_currentPage < onboardingData.length - 1)
              Positioned(
                bottom: 30,
                right: 30,
                child: FloatingActionButton(
                  onPressed: () {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.ease,
                    );
                  },
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: const Icon(Icons.arrow_forward, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
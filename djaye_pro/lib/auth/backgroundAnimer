import 'package:flutter/material.dart';
import 'package:animated_background/animated_background.dart';

class AnimatedBackgroundDJAYE extends StatefulWidget {
  final Widget child;

  const AnimatedBackgroundDJAYE({super.key, required this.child});

  @override
  State<AnimatedBackgroundDJAYE> createState() => _AnimatedBackgroundDJAYEState();
}

class _AnimatedBackgroundDJAYEState extends State<AnimatedBackgroundDJAYE>
    with TickerProviderStateMixin {
  late List<Color> colors1;
  late List<Color> colors2;
  late List<Color> colors3;
  int currentSet = 1;

  @override
  void initState() {
    super.initState();
    colors1 = [Colors.black, const Color(0xFF8E24AA), const Color(0xFFEC407A)];
    colors2 = [Colors.black, const Color(0xFF29B6F6), const Color(0xFFD32F2F)];
    colors3 = [Colors.black, const Color(0xFF7C4DFF), const Color(0xFF00E5FF)];

    Future.delayed(const Duration(seconds: 0), _animateBackground);
  }

  void _animateBackground() async {
    while (mounted) {
      await Future.delayed(const Duration(seconds: 5));
      setState(() {
        currentSet = (currentSet % 3) + 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Color> currentColors;
    switch (currentSet) {
      case 1:
        currentColors = colors1;
        break;
      case 2:
        currentColors = colors2;
        break;
      default:
        currentColors = colors3;
    }

    return AnimatedBackground(
      behaviour: RandomParticleBehaviour(
        options: ParticleOptions(
          baseColor: Colors.white.withOpacity(0.2),
          spawnOpacity: 0.3,
          opacityChangeRate: 0.05,
          minOpacity: 0.05,
          maxOpacity: 0.4,
          spawnMinSpeed: 10.0,
          spawnMaxSpeed: 40.0,
          spawnMinRadius: 1.0,
          spawnMaxRadius: 4.0,
          particleCount: 100,
          image: null,
        ),
      ),
      vsync: this,
      child: AnimatedContainer(
        duration: const Duration(seconds: 5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: currentColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}

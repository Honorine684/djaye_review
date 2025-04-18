import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

class AnimatedBackgroundDJAYE extends StatefulWidget {
  final Widget child;

  const AnimatedBackgroundDJAYE({Key? key, required this.child}) : super(key: key);

  @override
  _AnimatedBackgroundDJAYEState createState() => _AnimatedBackgroundDJAYEState();
}

class _AnimatedBackgroundDJAYEState extends State<AnimatedBackgroundDJAYE>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_MovingCircle> _circles = [];

  @override
  void initState() {
    super.initState();
    _initCircles();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..addListener(() {
        setState(() {
          for (var circle in _circles) {
            circle.updatePosition();
          }
        });
      });
    _controller.repeat();
  }

  void _initCircles() {
    final random = Random();
    final colors = [
      const Color.fromARGB(255, 86, 27, 250),
      const Color.fromARGB(255, 145, 145, 145),
      const Color.fromARGB(255, 221, 17, 85),
      const Color.fromARGB(255, 245, 23, 23),
      const Color.fromARGB(255, 18, 99, 241),
      Colors.cyanAccent,
      Colors.purpleAccent,
    ];
    for (int i = 0; i < 10; i++) {
      _circles.add(_MovingCircle(
        position: Offset(random.nextDouble() * 400, random.nextDouble() * 800),
        velocity: Offset(random.nextDouble() * 2 - 1, random.nextDouble() * 2 - 1),
        radius: 100 + random.nextDouble() * 60,
        color: colors[random.nextInt(colors.length)],
      ));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CustomPaint(
          painter: _BackgroundPainter(_circles),
          size: MediaQuery.of(context).size,
        ),
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), // flou intensifié
            child: Container(
              color: Colors.black.withOpacity(0.10), // fond noir semi-transparent
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _MovingCircle {
  Offset position;
  Offset velocity;
  final double radius;
  final Color color;

  _MovingCircle({
    required this.position,
    required this.velocity,
    required this.radius,
    required this.color,
  });

  void updatePosition() {
    position += velocity;

    if (position.dx < 0 || position.dx > 400) {
      velocity = Offset(-velocity.dx, velocity.dy);
    }
    if (position.dy < 0 || position.dy > 800) {
      velocity = Offset(velocity.dx, -velocity.dy);
    }
  }
}

class _BackgroundPainter extends CustomPainter {
  final List<_MovingCircle> circles;

  _BackgroundPainter(this.circles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..blendMode = BlendMode.plus;

    for (var circle in circles) {
      paint.color = circle.color.withOpacity(0.10);
      canvas.drawCircle(circle.position, circle.radius, paint);
    }
  }
  @override
  bool shouldRepaint(covariant _BackgroundPainter oldDelegate) => true;
}
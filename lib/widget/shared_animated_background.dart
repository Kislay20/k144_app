// In lib/widgets/shared_animated_background.dart
import 'package:animated_gradient/animated_gradient.dart';
import 'package:flutter/material.dart';

class SharedAnimatedBackground extends StatelessWidget {
  final Widget child;
  const SharedAnimatedBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedGradient(
      colors: const [Color(0xFF000000), Color(0xFF1A237E)],
      child: child,
    );
  }
}
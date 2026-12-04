import 'package:animated_splash_screen/animated_splash_screen.dart';
import 'package:flutter/material.dart';

import '../home/home_screen.dart';

/// Full-screen intro animation that plays once when the app opens.
/// After the animation completes, it pushes the home screen.
class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedSplashScreen(
      duration: 5000,
      splash: Image.asset(
        'assets/videos/start_animation.gif',
        fit: BoxFit.cover,
      ),
      nextScreen: const HomeScreen(),
      splashTransition: SplashTransition.fadeTransition,
      backgroundColor: Colors.transparent,
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../home/home_screen.dart';

/// Full-screen intro animation that plays after the native splash screen.
/// Shows start_animation.gif for 5 seconds, then navigates to HomeScreen.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Show GIF for 5 seconds, then navigate to home
    _timer = Timer(const Duration(seconds: 5), _goNext);
  }

  void _goNext() {
    _timer?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: _goNext,
        child: SizedBox.expand(
          child: Image.asset(
            'assets/videos/start_animation.gif',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

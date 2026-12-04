import 'dart:async';

import 'package:flutter/material.dart';

import '../home/home_screen.dart';

/// Full-screen intro animation sequence:
/// 1. splash_logo.png for 1 second
/// 2. start_animation.gif for 5 seconds
/// 3. HomeScreen
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  Timer? _timer;
  int _phase = 0; // 0 = logo, 1 = gif, 2 = done

  @override
  void initState() {
    super.initState();
    // Phase 0: Show splash_logo.png for 1 second, then go to phase 1
    _timer = Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => _phase = 1);
      // Phase 1: Show start_animation.gif for 5 seconds, then go home
      _timer = Timer(const Duration(seconds: 5), _goNext);
    });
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
          child: _phase == 0
              ? Image.asset(
                  'assets/images/splash_logo.png',
                  fit: BoxFit.cover,
                )
              : Image.asset(
                  'assets/videos/start_animation.gif',
                  fit: BoxFit.cover,
                ),
        ),
      ),
    );
  }
}

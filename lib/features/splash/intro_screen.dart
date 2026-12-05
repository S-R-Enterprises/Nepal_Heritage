import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

/// Plays the branded intro animation after the native splash screen.
///
/// The splash artwork stays on screen until the video's first frame is ready,
/// so there is no blank/white flash between the native launch screen and the
/// animation. It advances to `/home` when the video completes, or after a
/// fallback timeout if the video cannot be decoded; the router then redirects
/// to the right first screen (home, login, welcome or location onboarding).
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  static const _splashLogo = 'assets/images/splash_logo.png';
  static const _introVideo = 'assets/videos/start_animation.mp4';

  VideoPlayerController? _controller;
  bool _navigated = false;
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    _startVideo();
    // Never trap the user on the intro if the video cannot be decoded.
    _fallbackTimer = Timer(const Duration(seconds: 12), _goHome);
  }

  Future<void> _startVideo() async {
    final controller = VideoPlayerController.asset(_introVideo);
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(false);
      controller.addListener(_onVideoChanged);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } on Object {
      await controller.dispose();
      // The splash logo and fallback timer cover the failure case.
    }
  }

  void _onVideoChanged() {
    if (_controller?.value.isCompleted ?? false) _goHome();
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _fallbackTimer?.cancel();

    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onVideoChanged);
      controller.dispose();
      _controller = null;
    }

    // Let the router decide the first real screen instead of pushing HomeScreen
    // directly, so auth/onboarding/admin redirects still apply.
    context.go('/home');
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onVideoChanged);
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: const Color(0xFF0B1F33),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goHome,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(_splashLogo, fit: BoxFit.cover),
            if (controller != null)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: controller.value.size.width,
                  height: controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../home/home_screen.dart';

/// Full-screen intro animation that plays once when the app opens.
/// After the video ends (or on tap), it pushes the home screen.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  VideoPlayerController? _controller;
  bool _videoReady = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final controller = VideoPlayerController.asset(
        'assets/videos/start_animation.mp4',
      );
      await controller.initialize();
      if (!mounted) return;
      controller.setLooping(true);
      controller.play();
      setState(() {
        _controller = controller;
        _videoReady = true;
      });
    } on Object {
      if (!mounted) return;
    }
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1F33),
      body: GestureDetector(
        onTap: _goNext,
        child: SizedBox.expand(
          child: _videoReady && _controller != null
              ? FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller!.value.size.width,
                    height: _controller!.value.size.height,
                    child: VideoPlayer(_controller!),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

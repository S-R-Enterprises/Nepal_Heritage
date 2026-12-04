import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/generated/app_localizations.dart';

/// Branded startup screen. Always zooms the app icon in, and plays the
/// start-animation MP4 behind it when the device codec supports it.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  VideoPlayerController? _videoController;
  bool _videoVisible = false;
  bool _videoFailed = false;

  @override
  void initState() {
    super.initState();

    // Icon zoom + fade animation (always runs).
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _logoScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    _controller.forward();

    // Attempt the MP4 animation; give it 1 second to initialize, then hide it
    // if it never becomes visible so the icon zoom still plays.
    _initVideo();

    // Auto-advance after the animation window.
    Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/home');
    });
  }

  Future<void> _initVideo() async {
    try {
      final controller = VideoPlayerController.asset(
        'assets/start_animation/start_animation.mp4',
      );
      await controller.initialize().timeout(
        const Duration(seconds: 1),
        onTimeout: () {
          throw TimeoutException('Video initialization timed out');
        },
      );
      if (!mounted) return;
      controller.setLooping(true);
      controller.play();
      setState(() {
        _videoController = controller;
        _videoVisible = true;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _videoFailed = true;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Video animation layer (only when it actually loads).
                if (_videoVisible && _videoController != null)
                  Container(
                    constraints: const BoxConstraints(
                      maxWidth: 320,
                      maxHeight: 320,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: AspectRatio(
                        aspectRatio: _videoController!.value.aspectRatio,
                        child: VideoPlayer(_videoController!),
                      ),
                    ),
                  )
                else if (!_videoFailed)
                  const SizedBox(height: 24),

                const SizedBox(height: 16),

                // App icon zoom-in animation (always animated).
                FadeTransition(
                  opacity: _logoFade,
                  child: ScaleTransition(
                    scale: _logoScale,
                    child: Semantics(
                      label: l10n.appTitle,
                      image: true,
                      child: Image.asset(
                        'assets/images/app_icon.jpeg',
                        width: 144,
                        height: 144,
                        filterQuality: FilterQuality.high,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                FadeTransition(
                  opacity: _logoFade,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.appTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: AppColors.creamLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.tagline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.gold,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/short_swipe_page_scroll_physics.dart';
import '../application/providers.dart';
import 'capture_screen.dart';
import 'discover_page.dart';
import 'memories_screen.dart';

/// Discover sits on the left, Camera in the middle and Memories above the
/// camera. Builders are injectable so navigation can be tested without
/// starting a real camera or opening a database.
class GemsPager extends ConsumerStatefulWidget {
  const GemsPager({
    super.key,
    this.discoverBuilder,
    this.cameraBuilder,
    this.memoriesBuilder,
  });

  final Widget Function(VoidCallback openCamera)? discoverBuilder;
  final Widget Function(
    bool active,
    VoidCallback openMemories,
    VoidCallback backToDiscover,
  )?
  cameraBuilder;
  final Widget Function(VoidCallback backToCamera)? memoriesBuilder;

  @override
  ConsumerState<GemsPager> createState() => _GemsPagerState();
}

class _GemsPagerState extends ConsumerState<GemsPager> {
  final PageController _horizontal = PageController();
  final PageController _vertical = PageController();
  static const _duration = Duration(milliseconds: 250);

  late final BottomNavController _bottomNav;
  int _horizontalPage = 0;
  int _verticalPage = 0;
  // The camera only opens when the user signals intent: tapping a camera
  // button or starting a swipe toward the camera page. Opening it on tab
  // entry made the whole Gems screen wait for hardware initialization.
  bool _prewarmCamera = false;

  @override
  void initState() {
    super.initState();
    _bottomNav = ref.read(showBottomNavProvider.notifier);
    // Riverpod forbids provider writes during widget lifecycle callbacks.
    // Reset after the first frame so reopening Gems restores the bottom tabs.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bottomNav.show();
    });
  }

  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  void _toCamera() {
    _warmCamera();
    _bottomNav.hide();
    _horizontal.animateToPage(
      1,
      duration: _duration,
      curve: Curves.easeOutCubic,
    );
  }

  void _warmCamera() {
    if (_prewarmCamera) return;
    setState(() => _prewarmCamera = true);
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.horizontal) return false;
    // Only warm once the finger actually moves the pager toward the camera.
    // A bare ScrollStartNotification can be emitted while the tab is still
    // settling, which used to boot the camera on Gems entry.
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        (notification.scrollDelta ?? 0) > 0) {
      _warmCamera();
    }
    return false;
  }

  void _toDiscover() {
    _horizontal.animateToPage(
      0,
      duration: _duration,
      curve: Curves.easeOutCubic,
    );
  }

  void _toMemories() {
    _bottomNav.hide();
    _vertical.animateToPage(1, duration: _duration, curve: Curves.easeOutCubic);
  }

  void _backToCamera() {
    _vertical.animateToPage(0, duration: _duration, curve: Curves.easeOutCubic);
  }

  void _onHorizontalPageChanged(int page) {
    setState(() => _horizontalPage = page);
    if (page == 0) {
      _bottomNav.show();
    } else {
      _bottomNav.hide();
    }
    if (page == 0 && _verticalPage == 1) {
      _vertical.jumpToPage(0);
      _verticalPage = 0;
    }
  }

  void _onVerticalPageChanged(int page) {
    setState(() => _verticalPage = page);
    if (_horizontalPage == 1) _bottomNav.hide();
  }

  Widget _discoverPage() {
    final builder = widget.discoverBuilder;
    if (builder != null) return builder(_toCamera);
    return DiscoverPage(onOpenCamera: _toCamera);
  }

  Widget _cameraPage() {
    final active = _horizontalPage == 1 && _verticalPage == 0;
    final builder = widget.cameraBuilder;
    if (builder != null) {
      return builder(active, _toMemories, _toDiscover);
    }
    return CaptureScreen(
      active: active,
      // Warm the camera only once the user starts swiping toward it or taps a
      // camera button, so entering the Gems tab never waits for the hardware.
      prewarm: _prewarmCamera,
      onOpenMemories: _toMemories,
      onBackToDiscover: _toDiscover,
    );
  }

  Widget _memoriesPage() {
    final builder = widget.memoriesBuilder;
    if (builder != null) return builder(_backToCamera);
    return MemoriesScreen(onBack: _backToCamera);
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: PageView(
        controller: _horizontal,
        physics: const ShortSwipePageScrollPhysics(),
        // Keep the camera page mounted while Discover is visible so a camera
        // the user already warmed stays ready while swiping.
        allowImplicitScrolling: true,
        onPageChanged: _onHorizontalPageChanged,
        children: [
          _discoverPage(),
          PageView(
            controller: _vertical,
            physics: const ShortSwipePageScrollPhysics(),
            scrollDirection: Axis.vertical,
            onPageChanged: _onVerticalPageChanged,
            children: [_cameraPage(), _memoriesPage()],
          ),
        ],
      ),
    );
  }
}

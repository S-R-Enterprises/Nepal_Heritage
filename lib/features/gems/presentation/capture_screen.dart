import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/providers.dart';
import '../data/location_service.dart';
import '../data/models/captured_fix.dart';
import 'widgets/location_help_dialog.dart';
import 'widgets/round_icon_button.dart';
import 'widgets/shutter_button.dart';

/// Camera-first entry point. Location permission is only checked here; the
/// first-launch screen is the sole place that shows a permission dialog.
class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({
    super.key,
    this.active = true,
    this.prewarm = false,
    this.onOpenMemories,
    this.onBackToDiscover,
  });

  /// False while Discover or Memories is on screen. The camera and GPS stream
  /// are only started while this page is actually visible.
  final bool active;

  /// Opens the camera while the page is still off-screen so the preview is
  /// ready when the user swipes in. GPS is still started only when [active].
  final bool prewarm;
  final VoidCallback? onOpenMemories;
  final VoidCallback? onBackToDiscover;

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  FlashMode _flash = FlashMode.off;
  late LocationService _location;
  LocationStatus _status = LocationStatus.unknown;
  Timer? _weakTimer;
  bool _busy = false;
  bool _booting = false;
  bool _weakAllowed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _location = ref.read(locationServiceProvider);
    if (_shouldBoot) _boot();
  }

  bool get _shouldBoot => widget.active || widget.prewarm;

  @override
  void didUpdateWidget(covariant CaptureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      if (widget.active) {
        _boot();
      } else {
        _stop();
      }
      return;
    }
    // The pager can flip prewarm on when the user starts a swipe or taps a
    // camera button, without making them the active page yet.
    if (widget.prewarm && !oldWidget.prewarm) _boot();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_shouldBoot) _boot();
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _releaseForBackground();
    }
  }

  void _stop() {
    _weakTimer?.cancel();
    _weakTimer = null;
    _weakAllowed = false;
    _location.stop();
    // A prewarmed camera stays open while the pager is mounted so swiping
    // back and forth does not reinitialize it. It is released when Gems
    // closes, the app backgrounds, or prewarm is off.
    if (!widget.prewarm) {
      _booting = false;
      unawaited(_closeCamera());
      if (mounted) setState(() => _status = LocationStatus.unknown);
    }
  }

  void _releaseForBackground() {
    _weakTimer?.cancel();
    _weakTimer = null;
    _weakAllowed = false;
    _location.stop();
    unawaited(_closeCamera());
  }

  Future<void> _boot() async {
    if (_booting || !mounted || !_shouldBoot) return;
    setState(() => _booting = true);
    try {
      // First-launch onboarding is handled by the router. The camera only
      // reads the saved permission and never shows a dialog itself.
      final status = await _location.checkStatus();
      if (!mounted || !_shouldBoot) return;
      setState(() => _status = status);
      if (status != LocationStatus.ready) {
        _location.stop();
        if (!widget.prewarm) await _closeCamera();
        return;
      }

      // Warm the hardware even while this page is off-screen. The preview is
      // then ready as soon as the pager finishes sliding over.
      await _prepareCamera();
      if (!mounted || !_shouldBoot || !widget.active) return;

      _location.start();
      _weakTimer ??= Timer(LocationService.weakOverrideAfter, () {
        if (mounted) setState(() => _weakAllowed = true);
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = errorText(error, AppLocalizations.of(context));
      });
    } finally {
      if (mounted) setState(() => _booting = false);
    }
  }

  Future<void> _prepareCamera() async {
    if (_camera?.value.isInitialized ?? false) return;

    final cameraPermission = await Permission.camera.request();
    if (!mounted || !_shouldBoot) return;
    if (!cameraPermission.isGranted) {
      setState(() {
        _error = AppLocalizations.of(context).cameraPermissionBody;
      });
      return;
    }

    if (_cameras.isEmpty) {
      _cameras = await availableCameras();
      if (!mounted || !_shouldBoot) return;
      if (_cameras.isEmpty) throw StateError('No camera found');
    }
    await _openCamera(_cameraIndex);
  }

  Future<void> _openCamera(int index) async {
    final controller = CameraController(
      _cameras[index],
      // 1080p keeps enough detail for the server's single 1600px re-encode.
      ResolutionPreset.veryHigh,
      enableAudio: false,
    );
    await controller.initialize();
    if (controller.value.isInitialized) {
      await controller.setFlashMode(_flash);
    }
    if (!mounted || !_shouldBoot) {
      await controller.dispose();
      return;
    }
    final old = _camera;
    setState(() {
      _camera = controller;
      _cameraIndex = index;
      _error = null;
    });
    await old?.dispose();
  }

  Future<void> _closeCamera() async {
    final camera = _camera;
    _camera = null;
    await camera?.dispose();
  }

  Future<void> _allowLocation() async {
    await _location.requestPermission();
    if (mounted && widget.active) _boot();
  }

  Future<void> _flip() async {
    if (_cameras.length < 2) return;
    await _openCamera((_cameraIndex + 1) % _cameras.length);
  }

  Future<void> _toggleFlash() async {
    final next = _flash == FlashMode.off ? FlashMode.auto : FlashMode.off;
    await _camera?.setFlashMode(next);
    if (mounted) setState(() => _flash = next);
  }

  Future<void> _shoot() async {
    final camera = _camera;
    if (_busy || camera == null || !camera.value.isInitialized) return;
    final l10n = AppLocalizations.of(context);
    final fix = _location.snapshotForShutter();
    if (fix == null) {
      _toast(l10n.gpsLocating);
      return;
    }
    if (fix.accuracyM > LocationService.maxAcceptedAccuracyM) {
      _toast(l10n.gpsMoveOutside);
      return;
    }
    if (!_location.isGoodEnough && !_weakAllowed) {
      _toast(l10n.gpsMoveOutside);
      return;
    }

    setState(() => _busy = true);
    try {
      final controller = await ref.read(captureControllerProvider.future);
      final shot = await controller.capture(camera: camera, fix: fix);
      if (!mounted) return;
      final sent = await context.push<bool>('/gems/preview', extra: shot);
      if (sent == true && mounted) {
        _toast('${l10n.sentToHiddenGems} ${l10n.reviewNotice}');
      }
    } on Object catch (error) {
      if (mounted) _toast(errorText(error, l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _weakTimer?.cancel();
    _location.stop();
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cameraReady = _camera?.value.isInitialized ?? false;
    final locationReady = _status == LocationStatus.ready;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (locationReady && cameraReady)
              CameraPreview(_camera!)
            else if (!locationReady)
              LocationHelpCard(
                status: _status,
                onAllow: _allowLocation,
                onOpenSettings: _location.openSettings,
              )
            else if (_error == null)
              const Center(child: CircularProgressIndicator())
            else
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  RoundIconButton(
                    icon: Icons.close,
                    tooltip: l10n.back,
                    onTap: () {
                      final back = widget.onBackToDiscover;
                      if (back != null) {
                        back();
                      } else {
                        context.go('/gems');
                      }
                    },
                  ),
                  const Spacer(),
                  if (locationReady) ...[
                    RoundIconButton(
                      icon: _flash == FlashMode.off
                          ? Icons.flash_off
                          : Icons.flash_auto,
                      tooltip: l10n.flash,
                      onTap: _toggleFlash,
                    ),
                    const SizedBox(width: 8),
                    RoundIconButton(
                      icon: Icons.cameraswitch,
                      tooltip: l10n.flipCamera,
                      onTap: _flip,
                    ),
                  ],
                ],
              ),
            ),
            if (locationReady)
              Positioned(
                left: 16,
                bottom: 140,
                child: TextButton.icon(
                  onPressed: () {
                    final openMemories = widget.onOpenMemories;
                    if (openMemories != null) {
                      openMemories();
                    } else {
                      context.push('/gems/mine');
                    }
                  },
                  icon: const Icon(
                    Icons.photo_library_outlined,
                    color: Colors.white,
                  ),
                  label: Text(
                    l10n.memories,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 36,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDeep.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      l10n.capturePrivacyHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<CapturedFix?>(
                    stream: _location.fixes,
                    initialData: _location.current,
                    builder: (context, snapshot) {
                      final accuracy =
                          snapshot.data?.accuracyM ?? double.infinity;
                      final canCapture =
                          accuracy <= LocationService.maxAcceptedAccuracyM &&
                          (accuracy <= LocationService.goodEnoughM ||
                              _weakAllowed);
                      return ShutterButton(
                        enabled: locationReady && cameraReady && canCapture,
                        busy: _busy,
                        onTap: _shoot,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

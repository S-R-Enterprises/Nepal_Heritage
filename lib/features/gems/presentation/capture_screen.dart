import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/storage/app_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/providers.dart';
import '../data/location_service.dart';
import '../data/models/captured_fix.dart';
import 'widgets/accuracy_chip.dart';
import 'widgets/location_help_dialog.dart';
import 'widgets/round_icon_button.dart';
import 'widgets/shutter_button.dart';

/// Camera-first entry point. Location permission is only checked here; the
/// first-launch screen is the sole place that shows a permission dialog.
class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key});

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
  bool _weakTimerElapsed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _location = ref.read(locationServiceProvider);
    _boot();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _status != LocationStatus.ready) {
      _boot();
    }
  }

  Future<void> _boot() async {
    if (_booting || !mounted) return;
    setState(() => _booting = true);
    try {
      if (!ref.read(locationOnboardingProvider).alreadyAsked) {
        await context.push('/gems/location-onboarding');
        if (!mounted) return;
      }

      final status = await _location.checkStatus();
      if (!mounted) return;
      setState(() => _status = status);
      if (status != LocationStatus.ready) {
        _location.stop();
        await _closeCamera();
        return;
      }

      final cameraPermission = await Permission.camera.request();
      if (!mounted) return;
      if (!cameraPermission.isGranted) {
        setState(() {
          _error = AppLocalizations.of(context).cameraPermissionBody;
        });
        return;
      }

      _location.start();
      _weakTimer ??= Timer(LocationService.weakOverrideAfter, () {
        if (mounted) setState(() => _weakTimerElapsed = true);
      });

      if (_camera?.value.isInitialized ?? false) return;
      _cameras = await availableCameras();
      if (_cameras.isEmpty) throw StateError('No camera found');
      await _openCamera(0);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = errorText(error, AppLocalizations.of(context));
      });
    } finally {
      if (mounted) setState(() => _booting = false);
    }
  }

  Future<void> _openCamera(int index) async {
    final controller = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
    );
    await controller.initialize();
    if (controller.value.isInitialized) {
      await controller.setFlashMode(_flash);
    }
    if (!mounted) {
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
    if (mounted) _boot();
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
        if (!ref.read(backgroundTipShownProvider)) {
          await ref.read(backgroundTipShownProvider.notifier).markShown();
          if (mounted) _showBackgroundTip(l10n);
        }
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

  Future<void> _showBackgroundTip(AppLocalizations l10n) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.backgroundTipTitle),
          content: Text(l10n.backgroundTipBody),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.gotIt),
            ),
          ],
        ),
      );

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
                    onTap: () => context.go('/gems'),
                  ),
                  const Spacer(),
                  StreamBuilder<CapturedFix?>(
                    stream: _location.fixes,
                    initialData: _location.current,
                    builder: (context, snapshot) => AccuracyChip(
                      fix: snapshot.data,
                      weakOverride: _weakAllowed,
                    ),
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
                  onPressed: () => context.push('/gems/mine'),
                  icon: const Icon(Icons.photo_library_outlined, color: Colors.white),
                  label: Text(
                    l10n.mySubmissions,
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
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ),
                  if (_weakTimerElapsed && !_weakAllowed) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() => _weakAllowed = true),
                      child: Text(l10n.gpsWeakContinue),
                    ),
                  ],
                  const SizedBox(height: 12),
                  StreamBuilder<CapturedFix?>(
                    stream: _location.fixes,
                    initialData: _location.current,
                    builder: (context, snapshot) {
                      final accuracy = snapshot.data?.accuracyM ?? double.infinity;
                      final good = accuracy <= LocationService.goodEnoughM;
                      final weakAllowed =
                          _weakTimerElapsed &&
                          _weakAllowed &&
                          accuracy <= LocationService.maxAcceptedAccuracyM;
                      return ShutterButton(
                        enabled: locationReady && cameraReady && (good || weakAllowed),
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

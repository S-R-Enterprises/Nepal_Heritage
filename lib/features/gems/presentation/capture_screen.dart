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
import 'widgets/accuracy_chip.dart';
import 'widgets/location_help_dialog.dart';
import 'widgets/shutter_button.dart';

class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key, this.existingUuid});

  /// When set, this shutter adds photo 2 or 3 to an existing draft.
  final String? existingUuid;

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  CameraController? _camera;
  late LocationService _location;
  Timer? _weakTimer;
  bool _busy = false;
  bool _weakAllowed = false;
  bool _weakTimerElapsed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _location = ref.read(locationServiceProvider);
    _boot();
  }

  Future<void> _boot() async {
    final status = await _location.ensurePermission();
    if (!mounted) return;
    if (status != LocationStatus.ready) {
      await showLocationHelpDialog(
        context,
        status: status,
        openSettings: _location.openSettings,
      );
      if (!mounted) return;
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
    // The guide requires a 45 s wait before the weak-location option is even
    // offered, and the user must explicitly choose it.
    _weakTimer = Timer(LocationService.weakOverrideAfter, () {
      if (mounted) setState(() => _weakTimerElapsed = true);
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No camera found');
      final controller = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = errorText(error, AppLocalizations.of(context));
      });
    }
  }

  Future<void> _shoot() async {
    if (_busy || _camera == null || !_camera!.value.isInitialized) return;
    final l10n = AppLocalizations.of(context);
    final fix = _location.snapshotForShutter();
    if (fix == null || (!_location.isGoodEnough && !_weakAllowed)) {
      _toast(fix == null ? l10n.gpsLocating : l10n.gpsMoveOutside);
      return;
    }

    setState(() => _busy = true);
    try {
      final controller = await ref.read(captureControllerProvider.future);
      final id = await controller.capture(
        camera: _camera!,
        fix: fix,
        localUuid: widget.existingUuid,
      );
      if (!mounted) return;
      if (widget.existingUuid != null) {
        ref.invalidate(gemPhotosProvider(widget.existingUuid!));
        Navigator.of(context).pop();
      } else {
        // Keep the dashboard (or My Submissions) underneath this step so the
        // details screen always has somewhere to go back to.
        context.pushReplacement('/gems/new/$id/details');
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
    _weakTimer?.cancel();
    _location.stop();
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cameraReady = _camera?.value.isInitialized ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (cameraReady)
              CameraPreview(_camera!)
            else
              Center(
                child: _error == null
                    ? const CircularProgressIndicator()
                    : Padding(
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
                  CircleAvatar(
                    backgroundColor: AppColors.surfaceDeep.withValues(
                      alpha: 0.8,
                    ),
                    child: IconButton(
                      tooltip: l10n.back,
                      onPressed: () {
                        if (widget.existingUuid != null) {
                          Navigator.of(context).pop();
                        } else {
                          context.go('/gems');
                        }
                      },
                      icon: const Icon(Icons.close, color: AppColors.white),
                    ),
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
                ],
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
                      l10n.captureGuidance,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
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
                      final good =
                          snapshot.data != null &&
                          snapshot.data!.accuracyM <=
                              LocationService.goodEnoughM;
                      return ShutterButton(
                        enabled: good || _weakAllowed,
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

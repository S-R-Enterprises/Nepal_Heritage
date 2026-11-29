import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/capture_controller.dart';
import '../application/providers.dart';
import '../data/gallery_service.dart';

/// Step 2 of the camera flow: Send, Save to phone, both, or discard. The user
/// types nothing; editors fill in the place details later.
class CapturePreviewScreen extends ConsumerStatefulWidget {
  const CapturePreviewScreen({super.key, required this.shot});

  final CapturedShot shot;

  @override
  ConsumerState<CapturePreviewScreen> createState() => _CapturePreviewScreenState();
}

class _CapturePreviewScreenState extends ConsumerState<CapturePreviewScreen> {
  bool _sending = false;
  bool _saved = false;

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _send() async {
    if (_sending) return; // A double tap must never create two gems.
    setState(() => _sending = true);
    final l10n = AppLocalizations.of(context);
    try {
      final controller = await ref.read(captureControllerProvider.future);
      await controller.send(widget.shot);
      // Starts immediately when online; otherwise Workmanager takes over.
      unawaited(ref.read(syncServiceProvider.future).then((sync) => sync.runOnce()));
      if (!mounted) return;
      context.pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      _toast(errorText(error, l10n));
      setState(() => _sending = false);
    }
  }

  Future<void> _save() async {
    if (_saved) return;
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(galleryServiceProvider)
        .saveToPhone(widget.shot.tempPath);
    if (!mounted) return;
    switch (result) {
      case SaveResult.saved:
        setState(() => _saved = true);
        _toast(l10n.photoSaved);
      case SaveResult.denied:
        _toast(l10n.photoSaveDenied);
      case SaveResult.failed:
        _toast(l10n.photoSaveFailed);
    }
  }

  Future<void> _close() async {
    if (_sending) return;
    final l10n = AppLocalizations.of(context);
    if (!_saved) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.discardPhotoTitle),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.discardPhoto),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (discard != true) return;
    }
    final controller = await ref.read(captureControllerProvider.future);
    await controller.discard(widget.shot);
    if (!mounted) return;
    context.pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(File(widget.shot.tempPath), fit: BoxFit.cover),
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _RoundIconButton(
                    icon: Icons.close,
                    tooltip: l10n.back,
                    onTap: _close,
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${l10n.previewLocationSaved} '
                        '(±${widget.shot.fix.accuracyM.round()} m)',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _LabeledRoundButton(
                            icon: _saved ? Icons.check : Icons.download,
                            label: _saved ? l10n.photoSaved : l10n.saveToPhone,
                            onTap: _saved ? () {} : _save,
                          ),
                          const Spacer(),
                          FilledButton.icon(
                            onPressed: _sending ? null : _send,
                            icon: _sending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send),
                            label: Text(l10n.sendToHiddenGems),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surfaceDeep.withValues(alpha: 0.7),
            shape: BoxShape.circle,
          ),
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, color: AppColors.white),
          ),
        ),
      ),
    );
  }
}

class _LabeledRoundButton extends StatelessWidget {
  const _LabeledRoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.surfaceDeep.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.white),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 90),
              child: Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

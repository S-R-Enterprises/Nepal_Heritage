import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/scan_data.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  final MobileScannerController _camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
  );
  final TextEditingController _manual = TextEditingController();

  ScanOutcome? _result;
  String? _error;
  bool _busy = false;
  bool _torchOn = false;
  String? _lastCode;

  @override
  void dispose() {
    _manual.dispose();
    _camera.dispose();
    super.dispose();
  }

  Future<void> _check(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final outcome = await ref.read(scanRepositoryProvider).scan(trimmed);
      if (!mounted) return;
      setState(() {
        _result = outcome;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = errorText(error, AppLocalizations.of(context));
        _busy = false;
        _lastCode = null;
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy || _result != null) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value == null || value.isEmpty || value == _lastCode) continue;
      _lastCode = value;
      _check(value);
      return;
    }
  }

  void _scanNext() {
    setState(() {
      _result = null;
      _error = null;
      _lastCode = null;
    });
  }

  Future<void> _toggleTorch() async {
    try {
      await _camera.toggleTorch();
      if (mounted) setState(() => _torchOn = !_torchOn);
    } catch (_) {
      // Camera may be unavailable; manual entry still works.
    }
  }

  Future<void> _openManualEntry() async {
    _manual.clear();
    final value = await showDialog<String>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(l10n.scannerManualTitle),
          content: TextField(
            controller: _manual,
            autofocus: true,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.none,
            decoration: InputDecoration(
              labelText: l10n.scannerCodeLabel,
              hintText: l10n.scannerCodeHint,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_manual.text),
              child: Text(l10n.scannerSubmit),
            ),
          ],
        );
      },
    );

    if (value != null && value.trim().isNotEmpty) await _check(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(l10n.scannerTitle),
        actions: [
          IconButton(
            tooltip: l10n.scannerManualTitle,
            onPressed: _openManualEntry,
            icon: const Icon(Icons.keyboard_outlined),
          ),
          IconButton(
            tooltip: l10n.scannerTorch,
            onPressed: _toggleTorch,
            icon: Icon(_torchOn ? Icons.flashlight_on : Icons.flashlight_off),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _camera,
            onDetect: _onDetect,
            errorBuilder: (context, error) =>
                _CameraError(onManual: _openManualEntry),
          ),
          IgnorePointer(child: _ScanFrame(busy: _busy)),
          Positioned(
            left: 20,
            right: 20,
            top: 12,
            child: _HintBar(
              text: _busy ? l10n.scannerChecking : l10n.scannerHint,
              busy: _busy,
            ),
          ),
          if (_error != null)
            Positioned(
              left: 20,
              right: 20,
              bottom: 24,
              child: _ErrorCard(
                message: _error!,
                onRetry: _scanNext,
                onManual: _openManualEntry,
              ),
            ),
          if (_result != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: _ResultCard(outcome: _result!, onNext: _scanNext),
            ),
        ],
      ),
    );
  }
}

class _ScanFrame extends StatelessWidget {
  const _ScanFrame({required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context) {
    final color = busy ? AppColors.gold : Colors.white.withValues(alpha: 0.85);
    final preferred = Responsive.scaled(context, 260);
    return Center(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.biggest.shortestSide - 24;
          final size = available < preferred ? available : preferred;
          return SizedBox(
            width: size,
            height: size,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: color, width: 3),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HintBar extends StatelessWidget {
  const _HintBar({required this.text, required this.busy});

  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          if (busy)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          else
            const Icon(Icons.qr_code_scanner, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.onManual});

  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white70,
                size: 42,
              ),
              const SizedBox(height: 14),
              Text(
                l10n.scannerCameraUnavailable,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onManual,
                icon: const Icon(Icons.keyboard_outlined),
                label: Text(l10n.scannerManualTitle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.message,
    required this.onRetry,
    required this.onManual,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.wifi_off, color: AppColors.danger),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(
                child: TextButton(
                  onPressed: onManual,
                  child: Text(
                    l10n.scannerManualTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.outcome, required this.onNext});

  final ScanOutcome outcome;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final look = _lookFor(outcome.result, l10n);
    final ticket = outcome.ticket;
    final xp = outcome.xp;

    return Container(
      padding: const EdgeInsets.all(18),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.68,
      ),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(22),
        border: Border(top: BorderSide(color: look.color, width: 6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: look.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(look.icon, color: look.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        look.title,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(color: look.color),
                      ),
                      Text(
                        look.description,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (ticket != null) ...[
              const SizedBox(height: 14),
              _DetailRow(icon: Icons.person_outline, text: ticket.visitorName),
              _DetailRow(icon: Icons.place_outlined, text: ticket.siteName),
              _DetailRow(
                icon: Icons.confirmation_number_outlined,
                text: ticket.ticketTypeName,
              ),
              _DetailRow(
                icon: Icons.event_outlined,
                text: formatDate(ticket.validForDate, locale),
              ),
            ],
            if (xp != null && xp.awarded) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.bolt,
                          color: AppColors.goldDeep,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.scannerXpEarned(xp.points),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(color: AppColors.goldDeep),
                        ),
                      ],
                    ),
                    if (xp.levelUpName != null) ...[
                      const SizedBox(height: 4),
                      Text(l10n.scannerLevelUp(xp.levelUpName!)),
                    ],
                    for (final badge in xp.badgeNames)
                      Text(l10n.scannerBadgeEarned(badge)),
                  ],
                ),
              ),
            ] else if (outcome.isValid) ...[
              const SizedBox(height: 10),
              Text(
                xp?.awarded == false
                    ? l10n.scannerDailyLimit
                    : l10n.scannerNoXp,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onNext,
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(l10n.scannerNext),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _ResultLook _lookFor(String result, AppLocalizations l10n) {
    switch (result) {
      case 'valid':
        return _ResultLook(
          color: AppColors.forest,
          icon: Icons.check_circle_outline,
          title: l10n.scannerValidTitle,
          description: l10n.scannerValidDescription,
        );
      case 'already_used':
        return _ResultLook(
          color: AppColors.goldDeep,
          icon: Icons.replay_circle_filled_outlined,
          title: l10n.scannerAlreadyUsedTitle,
          description: l10n.scannerAlreadyUsedDescription,
        );
      case 'wrong_site':
        return _ResultLook(
          color: AppColors.danger,
          icon: Icons.wrong_location_outlined,
          title: l10n.scannerWrongSiteTitle,
          description: l10n.scannerWrongSiteDescription,
        );
      case 'expired':
        return _ResultLook(
          color: AppColors.muted,
          icon: Icons.schedule_outlined,
          title: l10n.scannerExpiredTitle,
          description: l10n.scannerExpiredDescription,
        );
      case 'not_yet_valid':
        return _ResultLook(
          color: AppColors.skyDeep,
          icon: Icons.event_outlined,
          title: l10n.scannerNotYetValidTitle,
          description: l10n.scannerNotYetValidDescription,
        );
      case 'cancelled':
        return _ResultLook(
          color: AppColors.muted,
          icon: Icons.block_outlined,
          title: l10n.scannerCancelledTitle,
          description: l10n.scannerCancelledDescription,
        );
      case 'not_paid':
        return _ResultLook(
          color: AppColors.goldDeep,
          icon: Icons.payments_outlined,
          title: l10n.scannerNotPaidTitle,
          description: l10n.scannerNotPaidDescription,
        );
      default:
        return _ResultLook(
          color: AppColors.danger,
          icon: Icons.cancel_outlined,
          title: l10n.scannerInvalidTitle,
          description: l10n.scannerInvalidDescription,
        );
    }
  }
}

class _ResultLook {
  const _ResultLook({
    required this.color,
    required this.icon,
    required this.title,
    required this.description,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String description;
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as latlong;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/providers.dart';
import '../data/queue_repository.dart';
import 'gem_navigation.dart';

/// Online-only pin adjustment. Map tiles are not bundled for offline use, so
/// this screen is disabled when there is no connection; the original GPS fix
/// is always preserved alongside the adjusted coordinates.
class PinAdjustmentScreen extends ConsumerStatefulWidget {
  const PinAdjustmentScreen({super.key, required this.localUuid});

  final String localUuid;

  @override
  ConsumerState<PinAdjustmentScreen> createState() =>
      _PinAdjustmentScreenState();
}

class _PinAdjustmentScreenState extends ConsumerState<PinAdjustmentScreen> {
  latlong.LatLng? _pin;
  bool _saving = false;
  bool _loaded = false;
  GemSubmission? _submission;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final submissions = ref.watch(localSubmissionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => exitGemFlow(context),
        ),
        title: Text(l10n.adjustPin),
        backgroundColor: AppColors.background,
      ),
      body: submissions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (items) {
          final match = items
              .where((row) => row.localUuid == widget.localUuid)
              .toList();
          if (match.isEmpty) {
            return Center(child: Text(l10n.gemSavedNoPhotos));
          }
          final submission = match.first;
          if (!_loaded) {
            _loaded = true;
            _submission = submission;
            _pin = latlong.LatLng(
              submission.adjLat ?? submission.lat,
              submission.adjLng ?? submission.lng,
            );
          }

          final original = latlong.LatLng(submission.lat, submission.lng);
          final pin = _pin ?? original;
          final moved = Geolocator.distanceBetween(
            original.latitude,
            original.longitude,
            pin.latitude,
            pin.longitude,
          );

          return Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: pin,
                  initialZoom: 17,
                  onTap: (_, position) {
                    if (mounted) setState(() => _pin = position);
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.nepalheritage.app',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: pin,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.pin_drop,
                          size: 40,
                          color: AppColors.goldBright,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDeep.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    moved < 1
                        ? l10n.adjustPinHint
                        : l10n.pinDistance(moved.toStringAsFixed(0)),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.goldBright,
        foregroundColor: AppColors.onGold,
        icon: const Icon(Icons.check),
        label: Text(l10n.save),
        onPressed: _saving ? null : _save,
      ),
    );
  }

  Future<void> _save() async {
    final submission = _submission;
    final pin = _pin;
    if (submission == null || pin == null) return;
    setState(() => _saving = true);
    try {
      final queue = await ref.read(queueRepositoryProvider.future);
      await queue.saveDetails(
        widget.localUuid,
        name: submission.name,
        category: submission.category,
        note: submission.note,
        isSacred: submission.isSacred,
        adjLat: pin.latitude,
        adjLng: pin.longitude,
      );
      if (!mounted) return;
      exitGemFlow(context);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

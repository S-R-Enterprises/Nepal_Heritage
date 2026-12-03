import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/admin_data.dart';

class AdminHotelsScreen extends ConsumerStatefulWidget {
  const AdminHotelsScreen({super.key});

  @override
  ConsumerState<AdminHotelsScreen> createState() => _AdminHotelsScreenState();
}

class _AdminHotelsScreenState extends ConsumerState<AdminHotelsScreen> {
  bool _unverifiedOnly = true;

  Future<void> _setVerified(AdminHotel hotel, bool verified) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(adminRepositoryProvider).verifyHotel(hotel.id, verified);
      ref.invalidate(adminHotelsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            verified
                ? l10n.adminHotelVerifiedDone
                : l10n.adminHotelUnverifiedDone,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hotels = ref.watch(adminHotelsProvider(_unverifiedOnly));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminHotels)),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(l10n.adminHotelsUnverifiedOnly),
                    selected: _unverifiedOnly,
                    onSelected: (_) => setState(() => _unverifiedOnly = true),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(l10n.adminHotelsAll),
                    selected: !_unverifiedOnly,
                    onSelected: (_) => setState(() => _unverifiedOnly = false),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: hotels.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminHotelsProvider),
              ),
              data: (rows) {
                if (rows.isEmpty) {
                  return EmptyState(
                    icon: Icons.hotel_outlined,
                    title: l10n.adminNoHotels,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.refresh(adminHotelsProvider(_unverifiedOnly).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final hotel = rows[index];
                      return _HotelCard(
                        hotel: hotel,
                        onToggle: () =>
                            _setVerified(hotel, !hotel.licenseVerified),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HotelCard extends StatelessWidget {
  const _HotelCard({required this.hotel, required this.onToggle});

  final AdminHotel hotel;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hotel.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hotel.siteName,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                InfoPill(
                  icon: hotel.licenseVerified
                      ? Icons.verified_outlined
                      : Icons.gpp_maybe_outlined,
                  label: hotel.licenseVerified
                      ? l10n.licenseVerified
                      : l10n.adminHotelUnverified,
                  color: hotel.licenseVerified
                      ? AppColors.success
                      : AppColors.goldDeep,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                InfoPill(
                  icon: Icons.hotel_outlined,
                  label: hotel.hotelType,
                  color: AppColors.skyDeep,
                ),
                if (hotel.locallyOwned)
                  InfoPill(
                    icon: Icons.home_work_outlined,
                    label: l10n.locallyOwned,
                    color: AppColors.forest,
                  ),
                if (hotel.sponsored)
                  InfoPill(
                    icon: Icons.campaign_outlined,
                    label: l10n.sponsored,
                    color: AppColors.purple,
                  ),
              ],
            ),
            if (hotel.contact != null && hotel.contact!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                hotel.contact!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onToggle,
              style: hotel.licenseVerified
                  ? OutlinedButton.styleFrom(foregroundColor: AppColors.danger)
                  : null,
              icon: Icon(
                hotel.licenseVerified ? Icons.close : Icons.check,
                size: 18,
              ),
              label: Text(
                hotel.licenseVerified
                    ? l10n.adminHotelUnverify
                    : l10n.adminHotelVerify,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

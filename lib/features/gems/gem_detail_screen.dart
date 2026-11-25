import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/gems_data.dart';

class GemDetailScreen extends ConsumerWidget {
  const GemDetailScreen({super.key, required this.gemId});

  final int gemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final gem = ref.watch(gemDetailProvider(gemId));

    return gem.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(gemDetailProvider(gemId)),
        ),
      ),
      data: (data) => Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 300,
              backgroundColor: AppColors.forest,
              foregroundColor: AppColors.creamLight,
              leading: IconButton(
                tooltip: l10n.back,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/gems');
                  }
                },
                icon: const Icon(Icons.arrow_back),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppNetworkImage(
                      url: data.coverUrl,
                      placeholderIcon: Icons.landscape_outlined,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xCC211D15)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      InfoPill(
                        icon: Icons.category_outlined,
                        label: gemCategoryLabel(data.category, l10n),
                        color: AppColors.forCategory(data.category),
                      ),
                      const SizedBox(width: 8),
                      InfoPill(
                        icon: Icons.fact_check_outlined,
                        label: _statusLabel(data.status, l10n),
                        color: _statusColor(data.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    data.name,
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.byName(data.submittedBy),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    l10n.about,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    data.description,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: 22),
                  Material(
                    color: AppColors.creamLight,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => launchUrl(
                        Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${data.latitude},${data.longitude}',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.outline),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.forest.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.place_outlined,
                                color: AppColors.forest,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.location,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.coordinates(
                                      data.latitude.toStringAsFixed(5),
                                      data.longitude.toStringAsFixed(5),
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              l10n.seeOnMap,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(color: AppColors.purple),
                            ),
                            const Icon(
                              Icons.open_in_new,
                              size: 16,
                              color: AppColors.purple,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (data.reviewNote != null &&
                      data.reviewNote!.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.goldDeep),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: AppColors.goldDeep,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.reviewNote,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(color: AppColors.goldDeep),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  data.reviewNote!,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (data.photos.length > 1) ...[
                    const SizedBox(height: 24),
                    Text(
                      l10n.photos,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: Responsive.scaled(context, 130),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: data.photos.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) => SizedBox(
                          width: Responsive.cardWidth(context, 170),
                          child: AppNetworkImage(
                            url: data.photos[index].url,
                            borderRadius: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _statusLabel(String status, AppLocalizations l10n) {
  switch (status) {
    case 'approved':
      return l10n.statusApproved;
    case 'rejected':
      return l10n.statusRejected;
    case 'needs_changes':
      return l10n.statusNeedsChanges;
    default:
      return l10n.statusPending;
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'approved':
      return AppColors.forest;
    case 'rejected':
      return AppColors.danger;
    case 'needs_changes':
      return AppColors.goldDeep;
    default:
      return AppColors.purpleAccent;
  }
}

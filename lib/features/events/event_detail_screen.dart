import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/events_data.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final int eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final event = ref.watch(eventDetailProvider(eventId));

    return event.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(eventDetailProvider(eventId)),
        ),
      ),
      data: (data) {
        final locale = Localizations.localeOf(context).languageCode;
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 230,
                backgroundColor: AppColors.purple,
                foregroundColor: AppColors.creamLight,
                leading: IconButton(
                  tooltip: l10n.back,
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/festivals');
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
                        borderRadius: 0,
                        placeholderIcon: Icons.celebration_outlined,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x22000000), Color(0xCC211D15)],
                          ),
                        ),
                      ),
                      Positioned(
                        right: -30,
                        bottom: -20,
                        child: Icon(
                          Icons.celebration_outlined,
                          size: 210,
                          color: AppColors.creamLight.withValues(alpha: 0.07),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 92, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (data.verified)
                              VerifiedBadge(label: l10n.verified),
                            const SizedBox(height: 10),
                            Text(
                              data.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.displaySmall
                                  ?.copyWith(color: AppColors.creamLight),
                            ),
                          ],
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
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        InfoPill(
                          icon: Icons.calendar_month_outlined,
                          label: formatDateRange(
                            data.startDate,
                            data.endDate,
                            locale,
                          ),
                          color: AppColors.goldDeep,
                        ),
                        InfoPill(
                          icon: Icons.place_outlined,
                          label: data.city,
                          color: AppColors.purple,
                        ),
                      ],
                    ),
                    if (data.nepaliDateText.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        data.nepaliDateText,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.muted),
                      ),
                    ],
                    if (data.description.isNotEmpty) ...[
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
                    ],
                    if (data.days.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      Text(
                        l10n.schedule,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      ...data.days.map(
                        (day) => _DayTile(day: day, locale: locale),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => context.go('/tickets'),
                      icon: const Icon(Icons.confirmation_number_outlined),
                      label: Text(l10n.buyTickets),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.locale});

  final EventDay day;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.purple,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${day.dayNumber}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.gold,
                    ),
                  ),
                ),
                Expanded(child: Container(width: 2, color: AppColors.outline)),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 2),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.creamLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            day.title,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        if (day.date != null)
                          Text(
                            formatShortDate(day.date, locale),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.goldDeep,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 13,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            day.place,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    if (day.notes != null && day.notes!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        day.notes!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (day.dayNumber > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          l10n.dayNumber(day.dayNumber),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

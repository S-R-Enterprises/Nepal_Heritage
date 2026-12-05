import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/tap_scale.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/events_data.dart';
import 'widgets/festival_calendar.dart';

const List<LinearGradient> _cardGradients = <LinearGradient>[
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.purple, Color(0xFF6A3C86)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.forest, AppColors.forestLight],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B4A2B), Color(0xFFB86B3D)],
  ),
];

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  DateTime? _selectedDate;

  bool _matchesSelectedDay(HeritageEvent event) {
    final day = _selectedDate;
    if (day == null) return true;
    final start = event.startDate;
    final end = event.endDate ?? start;
    if (start == null) return false;
    final normalized = DateTime(day.year, day.month, day.day);
    final from = DateTime(start.year, start.month, start.day);
    final to = DateTime(end!.year, end.month, end.day);
    return !normalized.isBefore(from) && !normalized.isAfter(to);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final events = ref.watch(eventsProvider);
    final gutter = Responsive.gutter(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.festivals),
        actions: [
          IconButton(
            tooltip: l10n.search,
            onPressed: () => context.push('/search'),
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: events.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(eventsProvider),
        ),
        data: (items) {
          final visible = items.where(_matchesSelectedDay).toList();
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(eventsProvider);
              await ref.read(eventsProvider.future);
            },
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 32),
              itemCount: visible.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return FestivalCalendar(
                    events: items,
                    selectedDate: _selectedDate,
                    onDateSelected: (date) =>
                        setState(() => _selectedDate = date),
                  );
                }
                if (visible.isEmpty) {
                  return EmptyState(
                    icon: Icons.celebration_outlined,
                    title: l10n.calendarNoEventsOnDay,
                  );
                }
                return TapScale(
                  child: _EventCard(
                    event: visible[index - 1],
                    index: index - 1,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.index});

  final HeritageEvent event;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.push('/events/${event.id}'),
        child: Ink(
          decoration: BoxDecoration(
            gradient: _cardGradients[index % _cardGradients.length],
            borderRadius: BorderRadius.circular(24),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned.fill(
                  child: AppNetworkImage(
                    url: event.coverUrl,
                    borderRadius: 0,
                    placeholderIcon: Icons.celebration_outlined,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _cardGradients[index % _cardGradients.length]
                              .colors
                              .first
                              .withValues(alpha: 0.55),
                          Colors.black.withValues(alpha: 0.78),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(
                    Responsive.isCompact(context) ? 16 : 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.creamLight.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.place_outlined,
                                    size: 13,
                                    color: AppColors.gold,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      event.city,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: AppColors.creamLight,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (event.verified)
                            VerifiedBadge(label: l10n.verified),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        event.name,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: AppColors.creamLight,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_outlined,
                            size: 15,
                            color: AppColors.gold,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              formatDateRange(
                                event.startDate,
                                event.endDate,
                                locale,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (event.nepaliDateText.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          event.nepaliDateText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.creamLight.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                      if (event.description.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          event.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.creamLight.withValues(alpha: 0.8),
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            l10n.viewDetails,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.creamLight,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward,
                            size: 15,
                            color: AppColors.gold,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

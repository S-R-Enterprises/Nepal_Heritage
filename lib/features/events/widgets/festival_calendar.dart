import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/events_data.dart';

/// Month calendar for the current year. Festival dates are marked from the
/// events returned by the API, so a new year's festivals appear automatically
/// as soon as they are published on the server.
class FestivalCalendar extends StatefulWidget {
  const FestivalCalendar({
    super.key,
    required this.events,
    required this.selectedDate,
    required this.onDateSelected,
  });

  final List<HeritageEvent> events;
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onDateSelected;

  @override
  State<FestivalCalendar> createState() => _FestivalCalendarState();
}

class _FestivalCalendarState extends State<FestivalCalendar> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
    });
  }

  List<HeritageEvent> _eventsOn(DateTime day) {
    final normalized = DateTime(day.year, day.month, day.day);
    return widget.events.where((event) {
      final start = event.startDate;
      final end = event.endDate ?? start;
      if (start == null) return false;
      final from = DateTime(start.year, start.month, start.day);
      final to = DateTime(end!.year, end.month, end.day);
      return !normalized.isBefore(from) && !normalized.isAfter(to);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final today = DateTime.now();
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = (DateTime(_month.year, _month.month, 1).weekday - 1) % 7;
    final weekdays = List.generate(
      7,
      (index) => DateFormat.E(locale).format(DateTime(2023, 1, 2 + index)),
    );
    final selected = widget.selectedDate;
    final selectedCount = selected == null ? 0 : _eventsOn(selected).length;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                color: AppColors.purple,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.calendarTitle,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    Text(
                      DateFormat.yMMMM(locale).format(_month),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.forest,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.calendarClearFilter,
                icon: const Icon(Icons.restore, size: 20),
                onPressed: () {
                  final now = DateTime.now();
                  setState(() => _month = DateTime(now.year, now.month));
                  widget.onDateSelected(null);
                },
              ),
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 22),
                onPressed: () => _changeMonth(-1),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 22),
                onPressed: () => _changeMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1,
            children: [
              ...weekdays.map(
                (label) => Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ),
              for (var index = 0; index < leading; index++)
                const SizedBox.shrink(),
              for (var day = 1; day <= daysInMonth; day++)
                _DayCell(
                  day: day,
                  eventCount: _eventsOn(
                    DateTime(_month.year, _month.month, day),
                  ).length,
                  isToday:
                      today.year == _month.year &&
                      today.month == _month.month &&
                      today.day == day,
                  isSelected:
                      selected != null &&
                      selected.year == _month.year &&
                      selected.month == _month.month &&
                      selected.day == day,
                  onTap: () {
                    final picked = DateTime(_month.year, _month.month, day);
                    widget.onDateSelected(
                      selected != null &&
                              selected.year == picked.year &&
                              selected.month == picked.month &&
                              selected.day == picked.day
                          ? null
                          : picked,
                    );
                  },
                ),
            ],
          ),
          if (selected != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedCount == 0
                        ? l10n.calendarNoEventsOnDay
                        : l10n.calendarEventCount(selectedCount),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: selectedCount == 0
                          ? AppColors.muted
                          : AppColors.purple,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => widget.onDateSelected(null),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.calendarClearFilter),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.eventCount,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final int day;
  final int eventCount;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = isSelected
        ? AppColors.purple
        : isToday
        ? AppColors.gold.withValues(alpha: 0.35)
        : Colors.transparent;
    final foreground = isSelected ? AppColors.creamLight : AppColors.ink;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
          border: isToday && !isSelected
              ? Border.all(color: AppColors.goldDeep)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: theme.textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: isToday || isSelected ? FontWeight.w800 : null,
              ),
            ),
            if (eventCount > 0)
              Container(
                margin: const EdgeInsets.only(top: 2),
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: AppColors.goldDeep,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

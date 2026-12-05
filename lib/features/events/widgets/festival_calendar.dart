import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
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
  late DateTime _today;
  late List<String> _weekdayLabels;

  // Built once per event-list change instead of scanning every event for all
  // 28-31 visible cells on every rebuild (including every date tap).
  final Map<DateTime, int> _eventCounts = <DateTime, int>{};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _today = DateTime(now.year, now.month, now.day);
    _buildEventCounts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Recomputed only when dependencies (e.g. locale) change, not per frame.
    final locale = Localizations.localeOf(context).toString();
    _weekdayLabels = List.generate(
      7,
      (index) => DateFormat.E(locale).format(DateTime(2023, 1, 2 + index)),
    );
    _today = DateTime.now();
  }

  @override
  void didUpdateWidget(FestivalCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.events, widget.events)) {
      _buildEventCounts();
    }
  }

  void _buildEventCounts() {
    _eventCounts.clear();
    for (final event in widget.events) {
      final start = event.startDate;
      if (start == null) continue;
      final end = event.endDate ?? start;
      var day = DateTime(start.year, start.month, start.day);
      final last = DateTime(end.year, end.month, end.day);
      while (!day.isAfter(last)) {
        final key = DateTime(day.year, day.month, day.day);
        _eventCounts[key] = (_eventCounts[key] ?? 0) + 1;
        day = DateTime(day.year, day.month, day.day + 1);
      }
    }
  }

  int _countOn(DateTime day) =>
      _eventCounts[DateTime(day.year, day.month, day.day)] ?? 0;

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final compact = Responsive.isCompact(context);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = (DateTime(_month.year, _month.month, 1).weekday - 1) % 7;
    final selected = widget.selectedDate;
    final selectedCount = selected == null ? 0 : _countOn(selected);
    // A full month name crowds the arrows on a 320 dp phone.
    final monthLabel =
        (compact ? DateFormat.yMMM(locale) : DateFormat.yMMMM(locale)).format(
          _month,
        );
    final iconButtonStyle = IconButton.styleFrom(
      minimumSize: Size.square(compact ? 38 : 44),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? 10 : 14,
        12,
        compact ? 10 : 14,
        12,
      ),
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
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        monthLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                style: iconButtonStyle,
                tooltip: l10n.calendarClearFilter,
                icon: const Icon(Icons.restore, size: 20),
                onPressed: () {
                  final now = DateTime.now();
                  setState(() {
                    _month = DateTime(now.year, now.month);
                    _today = DateTime(now.year, now.month, now.day);
                  });
                  widget.onDateSelected(null);
                },
              ),
              IconButton(
                style: iconButtonStyle,
                tooltip: l10n.back,
                icon: const Icon(Icons.chevron_left, size: 22),
                onPressed: () => _changeMonth(-1),
              ),
              IconButton(
                style: iconButtonStyle,
                tooltip: l10n.next,
                icon: const Icon(Icons.chevron_right, size: 22),
                onPressed: () => _changeMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 7 + leading + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 0,
              crossAxisSpacing: 0,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              if (index < 7) {
                return Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _weekdayLabels[index],
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                );
              }
              final cell = index - 7;
              if (cell < leading) return const SizedBox.shrink();

              final day = cell - leading + 1;
              final picked = DateTime(_month.year, _month.month, day);
              return _DayCell(
                day: day,
                eventCount: _countOn(picked),
                isToday:
                    _today.year == _month.year &&
                    _today.month == _month.month &&
                    _today.day == day,
                isSelected:
                    selected != null &&
                    selected.year == _month.year &&
                    selected.month == _month.month &&
                    selected.day == day,
                onTap: () => widget.onDateSelected(
                  selected != null &&
                          selected.year == picked.year &&
                          selected.month == picked.month &&
                          selected.day == picked.day
                      ? null
                      : picked,
                ),
              );
            },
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
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => widget.onDateSelected(null),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(l10n.calendarClearFilter),
                    ),
                  ),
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
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$day',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: isToday || isSelected ? FontWeight.w800 : null,
                  ),
                ),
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

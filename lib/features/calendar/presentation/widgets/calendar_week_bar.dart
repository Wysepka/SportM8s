import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:sportm8s/core/time/time_utility.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_bloc.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_event.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_day_tile.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';

/// Week strip used to filter the calendar by day. The arrows only change the
/// visible week; tapping a day selects it, tapping it again shows all days.
class CalendarWeekBar extends StatefulWidget{
  /// Days (at midnight) that get a dot.
  final Set<DateTime> eventDays;

  const CalendarWeekBar({super.key, required this.eventDays});

  @override
  State<StatefulWidget> createState() => _CalendarWeekBar();
}

class _CalendarWeekBar extends State<CalendarWeekBar>{
  /// Any day of the visible week.
  DateTime _visibleWeek = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final weekDays = TimeUtility.getDaysInRange(TimeUtility.getWeekRange(_visibleWeek));

    return BlocBuilder<CalendarQueryContainerBloc, CalendarQueryContainerState>(
      buildWhen: (previous, current) => previous.selectedDay != current.selectedDay,
      builder: (context, state) {
        final selectedDay = state.selectedDay;

        return CardContainer(
          marginHorizontal: 12,
          marginVertical: 8,
          paddingHorizontal: 8,
          paddingVertical: 8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: l10n?.calendar_PreviousWeek ?? 'Previous week',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _moveWeek(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Tooltip(
                      message: l10n?.calendar_PickDate ?? 'Pick a date',
                      child: InkWell(
                        onTap: () => _pickDate(selectedDay),
                        borderRadius: SportM8sRadius.smAll,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          // Long month names shrink instead of being cut off.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              children: [
                                Icon(Icons.calendar_month_rounded, size: 18, color: theme.colorScheme.primary),
                                const SizedBox(width: 6),
                                Text(
                                  _monthLabel(context, weekDays),
                                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n?.calendar_NextWeek ?? 'Next week',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _moveWeek(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                  const SizedBox(width: 4),
                  ChoiceChip(
                    label: Text(l10n?.calendar_Filter_AllDays ?? 'All days'),
                    selected: selectedDay == null,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => _selectDay(null),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final day in weekDays)
                    Expanded(
                      child: Builder(builder: (context) {
                        final isSelected = selectedDay != null && TimeUtility.isSameDate(selectedDay, day);
                        return CalendarDayTile(
                          day: day,
                          hasEvents: widget.eventDays.contains(day),
                          isSelected: isSelected,
                          onTap: () => _selectDay(isSelected ? null : day),
                        );
                      }),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// "December 2026"; a week across two months uses the month of its Thursday.
  String _monthLabel(BuildContext context, List<DateTime> weekDays) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final label = DateFormat('LLLL y', locale).format(weekDays[3]);
    return toBeginningOfSentenceCase(label, locale);
  }

  void _moveWeek(int weeks) {
    setState(() {
      _visibleWeek = DateTime(_visibleWeek.year, _visibleWeek.month, _visibleWeek.day + 7 * weeks);
    });
  }

  void _selectDay(DateTime? day) {
    context.read<CalendarQueryContainerBloc>().add(CalendarEventDayChangedEvent(day));
  }

  Future<void> _pickDate(DateTime? selectedDay) async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 1, now.month, now.day);
    final lastDate = DateTime(now.year + 1, now.month, now.day);
    final initial = selectedDay ?? now;

    final date = await showDatePicker(
      context: context,
      // The week arrows can go past the picker's range, so keep it inside.
      initialDate: initial.isBefore(firstDate) ? firstDate : (initial.isAfter(lastDate) ? lastDate : initial),
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) => SportM8sTheme.datePickerTheme(child, context),
    );

    if (date == null || !mounted) return;
    setState(() => _visibleWeek = date);
    _selectDay(date);
  }
}

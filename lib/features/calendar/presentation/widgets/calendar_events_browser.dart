import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_bloc.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_event.dart';
import 'package:sportm8s/features/calendar/domain/calendar_sections.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_tile.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/shared/l10n/relative_day_label.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:sportm8s/shared/widgets/empty_state.dart';

/// The scrollable event list: the non-empty [sections], each grouped by day.
/// Pull down to refresh.
class CalendarEventsBrowser extends StatelessWidget{
  final CalendarSections sections;
  final CurrentUser currentUser;
  final bool hasActiveFilters;
  final ValueChanged<MapEventData> onEventTap;
  final Future<void> Function() onRefresh;

  const CalendarEventsBrowser({
    super.key,
    required this.sections,
    required this.currentUser,
    required this.hasActiveFilters,
    required this.onEventTap,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: sections.isEmpty
            ? [_buildEmptyState(context, l10n)]
            : [
                ..._buildSection(
                  context,
                  title: l10n?.calendar_Section_Participating ?? 'Your upcoming events',
                  icon: Icons.check_circle_rounded,
                  color: SportM8sColors.success,
                  days: sections.participating,
                ),
                ..._buildSection(
                  context,
                  title: l10n?.calendar_Section_Upcoming ?? 'Upcoming events',
                  icon: Icons.event_available_rounded,
                  color: SportM8sColors.accent,
                  days: sections.upcoming,
                ),
                ..._buildSection(
                  context,
                  title: l10n?.calendar_Section_Past ?? 'Your past events',
                  icon: Icons.history_rounded,
                  color: SportM8sColors.textSecondary,
                  days: sections.past,
                ),
              ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppLocalizations? l10n) {
    return EmptyState(
      icon: Icons.event_busy_rounded,
      title: l10n?.calendar_Empty_Title ?? 'No events found',
      message: hasActiveFilters
          ? (l10n?.calendar_Empty_Filtered ?? 'Nothing matches your filters. Try another day, sport or distance.')
          : (l10n?.calendar_Empty_NoEvents ?? 'There are no upcoming events yet. Create one on the map!'),
      action: hasActiveFilters
          ? OutlinedButton.icon(
              onPressed: () => context.read<CalendarQueryContainerBloc>().add(CalendarFiltersClearedEvent()),
              icon: const Icon(Icons.filter_alt_off_rounded),
              label: Text(l10n?.calendar_Filter_Clear ?? 'Clear filters'),
            )
          : null,
    );
  }

  List<Widget> _buildSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required List<CalendarDay> days,
  }) {
    if (days.isEmpty) return const [];
    final textTheme = Theme.of(context).textTheme;

    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
      for (final calendarDay in days) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
          child: Text(
            relativeDayLabel(context, calendarDay.day),
            style: textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
        for (final event in calendarDay.events)
          Padding(
            key: ValueKey(event.eventID),
            padding: const EdgeInsets.only(bottom: 10),
            child: CalendarEventsTile(
              event: event,
              isCreator: currentUser.isCreatorOf(event),
              onTap: onEventTap,
            ),
          ),
      ],
    ];
  }
}

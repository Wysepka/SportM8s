import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_bloc.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_event.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';
import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_badge.dart';
import 'package:sportm8s/features/events/presentation/widgets/sport_type_picker.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Filter row above the event list: sport (opens a sheet), distance (opens a
/// menu) and a clear button while any filter is active.
class CalendarEventsSorter extends StatelessWidget{
  const CalendarEventsSorter({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BlocBuilder<CalendarQueryContainerBloc, CalendarQueryContainerState>(
      builder: (context, state) {
        final bloc = context.read<CalendarQueryContainerBloc>();
        final sport = state.queriedSportEventType;
        final hasSport = sport != SportEventType.Invalid;
        final distance = state.queriedEventDistanceType;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: _FilterPill(
                  leading: hasSport
                      ? SportBadge(sportType: sport, size: 22, ringWidth: 1.5, elevated: false)
                      : const Icon(Icons.sports_rounded, size: 18),
                  label: hasSport
                      ? SportEventUtils.getSportEventTypeToShortLocValue(sport, l10n)
                      : (l10n?.calendar_Filter_AllSports ?? 'All sports'),
                  isActive: hasSport,
                  onTap: () => _pickSport(context, bloc),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MenuAnchor(
                  menuChildren: [
                    for (final type in EventDistanceQueryType.values)
                      MenuItemButton(
                        leadingIcon: Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: type == distance ? Theme.of(context).colorScheme.primary : Colors.transparent,
                        ),
                        onPressed: () => bloc.add(CalendarEventDistanceChangedEvent(type)),
                        child: Text(_distanceLabel(type, l10n)),
                      ),
                  ],
                  builder: (context, controller, _) => _FilterPill(
                    leading: const Icon(Icons.near_me_rounded, size: 18),
                    label: _distanceLabel(distance, l10n),
                    isActive: distance != EventDistanceQueryType.All,
                    onTap: () => controller.isOpen ? controller.close() : controller.open(),
                  ),
                ),
              ),
              AnimatedSize(
                duration: SportM8sMotion.fast,
                curve: SportM8sMotion.standard,
                child: state.hasActiveFilters
                    ? IconButton(
                        tooltip: l10n?.calendar_Filter_Clear ?? 'Clear filters',
                        onPressed: () => bloc.add(CalendarFiltersClearedEvent()),
                        icon: const Icon(Icons.filter_alt_off_rounded),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _distanceLabel(EventDistanceQueryType type, AppLocalizations? l10n) {
    final km = type.maxKm;
    if (km == null) return l10n?.calendar_Filter_AnyDistance ?? 'Any distance';
    return l10n?.calendar_Filter_DistanceUpTo(km) ?? 'Up to $km km';
  }

  Future<void> _pickSport(BuildContext context, CalendarQueryContainerBloc bloc) async {
    final selected = await showModalBottomSheet<SportEventType>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _SportFilterSheet(selected: bloc.state.queriedSportEventType),
    );
    if (selected == null || bloc.isClosed) return;
    bloc.add(CalendarSportEventChangedEvent(selected));
  }
}

/// Closes with the tapped sport; [SportEventType.Invalid] means "all sports".
class _SportFilterSheet extends StatelessWidget {
  final SportEventType selected;

  const _SportFilterSheet({required this.selected});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n?.event_Title_SportType ?? 'Sport Type', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ChoiceChip(
              avatar: const Icon(Icons.sports_rounded, size: 18),
              label: Text(l10n?.calendar_Filter_AllSports ?? 'All sports'),
              selected: selected == SportEventType.Invalid,
              showCheckmark: false,
              onSelected: (_) => Navigator.of(context).pop(SportEventType.Invalid),
            ),
            const SizedBox(height: 4),
            SportTypePicker(
              selected: selected,
              onChanged: (type) => Navigator.of(context).pop(type),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final Widget leading;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterPill({required this.leading, required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final iconColor = isActive ? colorScheme.primary : colorScheme.onSurfaceVariant;

    return Material(
      color: isActive ? colorScheme.primary.withValues(alpha: 0.16) : colorScheme.surfaceContainerHigh,
      shape: StadiumBorder(
        side: BorderSide(color: isActive ? colorScheme.primary : colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: IconTheme.merge(
            data: IconThemeData(color: iconColor),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.expand_more_rounded, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

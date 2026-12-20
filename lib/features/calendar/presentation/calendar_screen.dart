import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/location/location_providers.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_bloc.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';
import 'package:sportm8s/features/calendar/domain/calendar_enums.dart';
import 'package:sportm8s/features/calendar/domain/calendar_sections.dart';
import 'package:sportm8s/features/calendar/domain/event_query_candidates.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_browser.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_sorter.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_week_bar.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/presentation/edit/map_edit_event.dart';
import 'package:sportm8s/features/events/presentation/join/map_join_event.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/shared/animations/fade_slide_in.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/shared/widgets/empty_state.dart';

class CalendarScreen extends StatefulWidget{

  final SportEventEngine sportEventEngine;

  const CalendarScreen(this.sportEventEngine, {super.key});

  @override
  State<StatefulWidget> createState() => _CalendarScreen();
}

class _CalendarScreen extends State<CalendarScreen>{

  @override
  void initState() {
    super.initState();
    widget.sportEventEngine.eventController.addListener(_onEventsChanged);

    // Opening the calendar again refreshes the position. The old one stays
    // visible until then, so distances don't flicker.
    final container = ProviderScope.containerOf(context, listen: false);
    if (container.exists(currentPositionProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) container.invalidate(currentPositionProvider);
      });
    }
  }

  @override
  void dispose() {
    widget.sportEventEngine.eventController.removeListener(_onEventsChanged);
    super.dispose();
  }

  /// The poll added or removed events.
  void _onEventsChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CalendarQueryContainerBloc>(
      create: (_) => CalendarQueryContainerBloc(),
      child: Scaffold(
        body: SafeArea(
          child: Consumer(
            builder: (context, ref, _) => ref.watch(currentUserProvider).when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => _buildUserError(context, ref),
              data: (currentUser) => _buildCalendar(currentUser),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserError(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return EmptyState(
      icon: Icons.cloud_off_rounded,
      title: l10n?.currentUser_LoadFailed ?? 'Could not load your account',
      action: FilledButton.icon(
        onPressed: () => ref.invalidate(currentUserProvider),
        icon: const Icon(Icons.refresh_rounded),
        label: Text(l10n?.common_Retry ?? 'Retry'),
      ),
    );
  }

  Widget _buildCalendar(CurrentUser currentUser) {
    // Split from the live (poll-updated) events on every build; only the
    // user's identity is cached.
    final events = [
      for (final data in widget.sportEventEngine.eventRepository.getMapSportEventDatas()) data.eventData,
    ];
    bool isMine(MapEventData event) => currentUser.isParticipantOf(event) || currentUser.isCreatorOf(event);

    return Column(
      children: [
        CalendarWeekBar(eventDays: CalendarSections.split(events, isMine: isMine).days),
        const CalendarEventsSorter(),
        const SizedBox(height: 4),
        Expanded(
          child: BlocBuilder<CalendarQueryContainerBloc, CalendarQueryContainerState>(
            builder: (context, query) => Consumer(
              builder: (context, ref, _) {
                final position = ref.watch(currentPositionProvider);

                // Only a distance filter has to wait for the position.
                if (query.queriedEventDistanceType != EventDistanceQueryType.All && !position.hasValue) {
                  return const Center(child: CircularProgressIndicator());
                }

                return FadeSlideIn(
                  // A new filter combination enters as a new list.
                  key: ValueKey((query.queriedSportEventType, query.queriedEventDistanceType, query.selectedDay)),
                  offset: const Offset(0, 0.03),
                  child: CalendarEventsBrowser(
                    sections: CalendarSections.split(
                      events.where((event) => CalendarEventQuery.matches(event, query, position.valueOrNull)),
                      isMine: isMine,
                    ),
                    currentUser: currentUser,
                    hasActiveFilters: query.hasActiveFilters,
                    onEventTap: _openEvent,
                    onRefresh: _refresh,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _refresh() async {
    await widget.sportEventEngine.update(force: true);
    if (mounted) setState(() {});
  }

  Future<void> _openEvent(MapEventData event) async{
    final currentUser = await readCurrentUserOrShowError(context,
        failedAction: AppLocalizations.of(context)?.apiAction_OpenEvent);

    if(!mounted || currentUser == null) return;

    // Derived from the event at tap time, never cached.
    bool isEventCreator = currentUser.isCreatorOf(event);
    bool isEventPastDate = EventUtility.isEventPastDate(event);
    EventTimeDisplayType eventTimeDisplayType = EventUtility.eventTimeDisplayType(event, isEventCreator);
    String eventScreenTitleLocValue = EventUtility.getEventTimeDisplayTitleLocValue(eventTimeDisplayType , AppLocalizations.of(context));

    await Navigator.of(context).push(
      MaterialPageRoute(builder:
        (context) => Scaffold(
          appBar: AppBar(
              title: Text(eventScreenTitleLocValue)
          ),
          body: SafeArea(
            child: (isEventCreator && !isEventPastDate) ?
              MapEditEvent(
                  mapEventData: event,
                  onEditEvent: _onEditEvent,
                  onDeletedEvent: _onDeleteEvent
              )
              :
              MapJoinEvent(
                event,
                widget.sportEventEngine.sportService,
                _onUserButtonRequestSend,
                widget.sportEventEngine.eventRepository as MainSportEventRepository,
              )
          ),
        )
    ));

    // Joining / leaving / deleting on that screen changes which section the
    // event belongs to, so rebuild the list to re-split it.
    if(mounted) {
      setState(() {});
    }
  }

  Future<void> _onUserButtonRequestSend(UserEventRequestType requestType) async {
    await widget.sportEventEngine.update(force: true);
  }

  Future<void> _onEditEvent(MapEventData mapEventData) async{
    ApiResult<bool> result = await widget.sportEventEngine.sportService.updateMapEventData(mapEventData);

    if(mounted) {
      showApiError(context, result, failedAction: AppLocalizations.of(context)?.apiAction_UpdateEvent);
    }

    await widget.sportEventEngine.update();
  }

  void _onDeleteEvent(BuildContext otherContext) {
    Navigator.of(context).pop();
    widget.sportEventEngine.update();
  }

}

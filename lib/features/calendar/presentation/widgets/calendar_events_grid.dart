
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_bloc.dart';
import 'package:sportm8s/features/calendar/bloc/calendar_query_container_state.dart';
import 'package:sportm8s/features/calendar/domain/event_query_candidates.dart';
import 'package:sportm8s/features/calendar/presentation/widgets/calendar_events_tile.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/core/location/location_utility.dart';
import 'package:sportm8s/core/time/time_utility.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:sportm8s/features/map/domain/map_sport_event_marker.dart';

class CalendarEventsGrid extends ConsumerStatefulWidget{

  final MainSportEventRepository mainSportEventRepository;
  final Function(CalendarEventsTile) calendarEventsTileClicked;

  const CalendarEventsGrid(this.mainSportEventRepository,this.calendarEventsTileClicked, {super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _CalendarEventsGrid();
}

class _CalendarEventsGrid extends ConsumerState<CalendarEventsGrid>{
  /// Created once: the grid is rebuilt after every event screen closes and
  /// must not re-fetch the location (and flash a spinner) each time.
  late final Future<LatLng> _currentLocationFuture;

  @override
  void initState() {
    super.initState();
    _currentLocationFuture = LocationUtility.loadCurrentUserLocation(LoggerService());
  }

  @override
  Widget build(BuildContext context) {
    return ref.watch(currentUserProvider).when(
      skipLoadingOnRefresh: false,
      loading: () => const Center(
        child: SizedBox(
          height: 16,
          width: 16,
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppLocalizations.of(context)?.currentUser_LoadFailed ?? "Could not load your account"),
            TextButton(
              onPressed: () => ref.invalidate(currentUserProvider),
              child: Text(AppLocalizations.of(context)?.common_Retry ?? "Retry"),
            ),
          ],
        ),
      ),
      data: (currentUser) => _buildGrid(currentUser),
    );
  }

  Widget _buildGrid(CurrentUser currentUser) {
    // The split is recomputed from the live (poll-updated) events on every
    // build; only the user's identity is cached.
    List<MapSportEventData> eventDatas = widget.mainSportEventRepository.getMapSportEventDatas();
    List<EventDateTimeContainer> sortedEventDatasByDate = EventUtility.sortMapEventDatasByDay(eventDatas);

    return FutureBuilder<LatLng>(
      future: _currentLocationFuture,
      builder: (context, snapshot) {

        if(snapshot.connectionState == ConnectionState.waiting){
          return Center(
            child: SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator(),
            ),
          );
        }

        if(snapshot.hasError){
          return Center(
            child: Text("Error ${snapshot.error!}"),
          );
        }

        if(!snapshot.hasData){
          return Center(
            child: Text("Could not fetch data"),
          );
        }

        String userID = currentUser.id;
        LatLng currentPosition = snapshot.data!;

        List<EventDateTimeContainer> pastParticipatedEvents = EventUtility.getEventDateTimeContainerWithUserID(sortedEventDatasByDate, userID, EventDataTimeType.Past);
        List<EventDateTimeContainer> upcomingParticipatingEvents = EventUtility.getEventDateTimeContainerWithUserID(sortedEventDatasByDate, userID , EventDataTimeType.Upcoming);
        List<EventDateTimeContainer> upcomingNonParticipatingEvents = sortedEventDatasByDate.where((x) => !upcomingParticipatingEvents.contains(x)).
                                                                      where((y) => y.eventDataTimeType == EventDataTimeType.Upcoming).toList();

        return BlocBuilder<CalendarQueryContainerBloc , CalendarQueryContainerState>(
          builder: (context, state) {
            List<EventDateTimeContainer> pastParticipatedEventsQueried = CalendarEventQuery.getEventDateTimeContainerQueried(pastParticipatedEvents, state, currentPosition );
            List<EventDateTimeContainer> upcomingParticipatingEventsQueried = CalendarEventQuery.getEventDateTimeContainerQueried(upcomingParticipatingEvents, state, currentPosition);
            List<EventDateTimeContainer> upcomingNonParticipantsEventsQueried = CalendarEventQuery.getEventDateTimeContainerQueried(upcomingNonParticipatingEvents, state, currentPosition);

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text("Past Participated Events", style: Theme
                          .of(context)
                          .textTheme
                          .titleMedium),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Divider(),
                  ),
                ),
                if(pastParticipatedEventsQueried.isNotEmpty)... {
                  for(int i = 0; i < pastParticipatedEventsQueried.length; i++)...{
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                        child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(TimeUtility.getRelativeDayLabel(
                                pastParticipatedEventsQueried[i].eventDateTime))
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                      sliver: SliverGrid(
                        delegate: SliverChildBuilderDelegate(
                              (context, index) =>
                              CalendarEventsTile(
                                  widget.calendarEventsTileClicked,
                                  pastParticipatedEventsQueried[i].mapEventDatas[index]),
                          childCount: pastParticipatedEventsQueried[i].mapEventDatas.length,
                        ),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                        child: Divider(),
                      ),
                    ),
                  },
                } else...{
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                      child: Text("Past events participations not found"),
                    ),
                  )
                },
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Divider(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text("Participating Events", style: Theme
                          .of(context)
                          .textTheme
                          .titleMedium),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Divider(),
                  ),
                ),
                if(upcomingParticipatingEventsQueried.isNotEmpty)...{
                  for(int i = 0; i < upcomingParticipatingEventsQueried.length; i++)...{
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                        child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(TimeUtility.getRelativeDayLabel(
                                upcomingParticipatingEventsQueried[i].eventDateTime))
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                      sliver: SliverGrid(
                        delegate: SliverChildBuilderDelegate(
                              (context, index) =>
                              CalendarEventsTile(
                                  widget.calendarEventsTileClicked,
                                  upcomingParticipatingEventsQueried[i]
                                      .mapEventDatas[index]),
                          childCount: upcomingParticipatingEventsQueried[i].mapEventDatas
                              .length,
                        ),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                        child: Divider(),
                      ),
                    ),
                  },
                } else...{
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                      child: Text("Upcoming event participations not found"),
                    ),
                  )
                },
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Divider(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text("Upcoming Events", style: Theme
                          .of(context)
                          .textTheme
                          .titleMedium),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Divider(),
                  ),
                ),
                if(upcomingNonParticipantsEventsQueried.isNotEmpty)...{
                  for(int i = 0; i < upcomingNonParticipantsEventsQueried.length; i++)...{
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Align(
                                alignment: Alignment.centerRight,
                                child: Text(TimeUtility.getRelativeDayLabel(
                                    upcomingNonParticipantsEventsQueried[i]
                                        .eventDateTime))
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                      sliver: SliverGrid(
                        delegate: SliverChildBuilderDelegate(
                              (context, index) =>
                              CalendarEventsTile(
                                widget.calendarEventsTileClicked,
                                upcomingNonParticipantsEventsQueried[i]
                                    .mapEventDatas[index],
                              ),
                          childCount: upcomingNonParticipantsEventsQueried[i].mapEventDatas
                              .length,
                        ),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                        child: Divider(),
                      ),
                    ),
                  },
                }
                else...{
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                      child: Text("Upcoming events not found"),
                    ),
                  )
                },
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Divider(),
                  ),
                ),
              ],
            );
          },
        );
      }
    );

    /*
    return GridView.builder(
        shrinkWrap: true,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8
        ),
        itemCount: eventDatas.length,
        itemBuilder: (context, index) {
          return CalendarEventsTile(widget.calendarEventsTileClicked , eventDatas[index]);
        }
    );

     */
  }

}
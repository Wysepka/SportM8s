import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/calendar/presentation/calendar_screen.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/features/map/engine/sport_event_calculator.dart';
import 'package:sportm8s/features/map/engine/sport_event_controller.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/home/presentation/home_drawer.dart';
import 'package:sportm8s/features/map/presentation/map_side_view.dart';
import 'package:sportm8s/features/map/presentation/map_side_view_controller.dart';
import 'package:sportm8s/features/user/presentation/change_display_profile_screen.dart';
import 'package:sportm8s/core/network/api_client.dart';
import 'package:sportm8s/features/events/data/events_api.dart';

import 'package:sportm8s/features/map/domain/map_enums.dart';

class HomeScreen extends StatefulWidget{
  const HomeScreen({super.key});

  @override
  State<StatefulWidget> createState() => _HomeScreen();
}

class _HomeScreen extends State<HomeScreen>{
  MapBodyType mapBodyType = MapBodyType.Map;
  final MainSportEventRepository mainSportEventRepository = MainSportEventRepository(LoggerService());
  late final SportEventEngine sportEventEngine;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    final serverServiceContainer = ProviderScope.containerOf(context , listen: false);
    final serverService = serverServiceContainer.read(apiClientProvider);
    // First screen after login: start loading the backend user ID now, so the
    // first marker / calendar tap usually finds it already cached.
    serverServiceContainer.read(currentUserProvider);

    sportEventEngine = SportEventEngine(SportEventController(), EventsApi(serverService), mainSportEventRepository ,SportEventCalculator());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      drawer: HomeDrawer(onMapBodyTypeChanged: onMapBodyTypeChanged,),
      body: getMapBodyWidget(),
    );
  }

  void onMapBodyTypeChanged(MapBodyType mapBodyType){
    setState(() {
      this.mapBodyType = mapBodyType;
    });
  }

  Widget getMapBodyWidget(){
    switch(mapBodyType){
      case MapBodyType.Invalid:
        throw Exception("Could not provide body widget for MapBodyType.Invalid");
      case MapBodyType.Map:
        return MapSideView(sportEventEngine , MapSideViewController());
      case MapBodyType.Calendar:
        return CalendarScreen(sportEventEngine);
      case MapBodyType.Profile:
        return ChangeDisplayProfileScreen();
    }
  }

}
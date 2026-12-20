import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/calendar/presentation/calendar_screen.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/home/presentation/account_sheet.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/features/map/engine/sport_event_calculator.dart';
import 'package:sportm8s/features/map/engine/sport_event_controller.dart';
import 'package:sportm8s/features/map/engine/sport_event_engine.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/map/presentation/map_side_view.dart';
import 'package:sportm8s/features/map/presentation/map_side_view_controller.dart';
import 'package:sportm8s/features/user/presentation/change_display_profile_screen.dart';
import 'package:sportm8s/core/network/api_client.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/brand_title.dart';

import 'package:sportm8s/features/map/domain/map_enums.dart';

class HomeScreen extends StatefulWidget{
  const HomeScreen({super.key});

  @override
  State<StatefulWidget> createState() => _HomeScreen();
}

class _HomeScreen extends State<HomeScreen>{
  /// Order of the bottom navigation destinations.
  static const List<MapBodyType> _tabs = [MapBodyType.Map, MapBodyType.Calendar, MapBodyType.Profile];

  MapBodyType mapBodyType = MapBodyType.Map;
  final MainSportEventRepository mainSportEventRepository = MainSportEventRepository(LoggerService());
  late final SportEventEngine sportEventEngine;

  /// Kept for the whole Home lifetime, so the map keeps its style, position and
  /// zoom when the user comes back from another tab (no new GPS fix / style load).
  final MapSideViewController _mapSideViewController = MapSideViewController();

  @override
  void initState() {
    super.initState();

    final serverServiceContainer = ProviderScope.containerOf(context , listen: false);
    final serverService = serverServiceContainer.read(apiClientProvider);
    // First screen after login: start loading the backend user ID now, so the
    // first marker / calendar tap usually finds it already cached.
    serverServiceContainer.read(currentUserProvider);

    sportEventEngine = SportEventEngine(SportEventController(), EventsApi(serverService), mainSportEventRepository ,SportEventCalculator());
  }

  @override
  void dispose() {
    sportEventEngine.dispose();
    _mapSideViewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 16,
        title: AnimatedSwitcher(
          duration: SportM8sMotion.medium,
          switchInCurve: SportM8sMotion.emphasized,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: _titleTransition,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.centerLeft,
            children: [...previous, if (current != null) current],
          ),
          child: KeyedSubtree(
            key: ValueKey(mapBodyType),
            child: _buildTitle(l10n),
          ),
        ),
        actions: [
          AccountAvatarButton(onEditProfile: () => onMapBodyTypeChanged(MapBodyType.Profile)),
          const SizedBox(width: 16),
        ],
      ),
      body: AnimatedSwitcher(
        duration: SportM8sMotion.medium,
        switchInCurve: SportM8sMotion.emphasized,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) =>
            _TabTransition(animation: animation, direction: _slideDirection, child: child),
        // Tabs are full-screen pages: give them tight constraints (the default
        // layout is a loose Stack, which can shrink e.g. the map).
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.expand,
          children: [...previous, if (current != null) current],
        ),
        child: KeyedSubtree(
          key: ValueKey(mapBodyType),
          child: getMapBodyWidget(),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabs.indexOf(mapBodyType),
        onDestinationSelected: (index) => onMapBodyTypeChanged(_tabs[index]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.map_outlined),
            selectedIcon: const Icon(Icons.map),
            label: l10n?.nav_Map ?? 'Map',
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month),
            label: l10n?.nav_Calendar ?? 'Calendar',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n?.nav_Profile ?? 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(AppLocalizations? l10n) {
    switch (mapBodyType) {
      case MapBodyType.Calendar:
        return Text(l10n?.nav_Calendar ?? 'Calendar');
      case MapBodyType.Profile:
        return Text(l10n?.nav_Profile ?? 'Profile');
      case MapBodyType.Map:
      case MapBodyType.Invalid:
        return const BrandTitle();
    }
  }

  static Widget _titleTransition(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(animation),
        child: child,
      ),
    );
  }

  void onMapBodyTypeChanged(MapBodyType mapBodyType){
    // Rebuilding with the same tab would hand MapSideView a fresh widget for
    // nothing; skip it.
    if (this.mapBodyType == mapBodyType) return;
    setState(() {
      _slideDirection = _tabs.indexOf(mapBodyType) > _tabs.indexOf(this.mapBodyType) ? 1 : -1;
      this.mapBodyType = mapBodyType;
    });
  }

  /// +1 when moving to a tab on the right, -1 to the left.
  double _slideDirection = 1;

  Widget getMapBodyWidget(){
    switch(mapBodyType){
      case MapBodyType.Invalid:
        throw Exception("Could not provide body widget for MapBodyType.Invalid");
      case MapBodyType.Map:
        return MapSideView(sportEventEngine , _mapSideViewController);
      case MapBodyType.Calendar:
        return CalendarScreen(sportEventEngine);
      case MapBodyType.Profile:
        return const ChangeDisplayProfileScreen(embedded: true);
    }
  }

}

/// Tab change: the incoming tab fades in while sliding horizontally from the
/// side of the tab it comes from ([direction] +1 = from the right); the
/// outgoing tab only fades out.
///
/// AnimatedSwitcher builds a child's transition once, when it comes in, and
/// later just reverses its animation, so "outgoing" is read from the
/// animation status on every frame.
class _TabTransition extends AnimatedWidget {
  final double direction;
  final Widget child;

  static const double _slideFraction = 0.08;

  const _TabTransition({
    required Animation<double> animation,
    required this.direction,
    required this.child,
  }) : super(listenable: animation);

  Animation<double> get _animation => listenable as Animation<double>;

  @override
  Widget build(BuildContext context) {
    final animation = _animation;
    final isOutgoing = animation.status == AnimationStatus.reverse;
    final dx = isOutgoing ? 0.0 : (1 - animation.value) * _slideFraction * direction;

    return FadeTransition(
      opacity: animation,
      child: FractionalTranslation(
        translation: Offset(dx, 0),
        child: child,
      ),
    );
  }
}

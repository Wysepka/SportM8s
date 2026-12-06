import 'package:flutter/material.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/presentation/join/map_event_join_scroll_view.dart';
import 'package:sportm8s/features/map/engine/sport_event_repository.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';
import 'package:sportm8s/features/events/data/events_api.dart';

import 'package:sportm8s/features/events/presentation/widgets/map_event_panel_container.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MapJoinEvent extends StatefulWidget
{
  final MapEventData mapEventData;
  final EventsApi serverSportService;
  final Future<void> Function(UserEventRequestType requestType) onUserButtonRequestSend;
  final SportEventRepository sportRepository;

  const MapJoinEvent(this.mapEventData, this.serverSportService , this.onUserButtonRequestSend , this.sportRepository, {super.key});

  @override
  State<StatefulWidget> createState() => _MapJoinEvent();

}

class _MapJoinEvent extends State<MapJoinEvent>{

  bool isPerformingAsyncOperation = false;

  @override
  Widget build(BuildContext context) {

    final l10n = AppLocalizations.of(context);
    return _getJoinEventMainPanelWidget(l10n);
  }

  Widget _getJoinEventMainPanelWidget(AppLocalizations? l10n){
    return MapEventPanelContainer(
        child: IgnorePointer(
          ignoring: isPerformingAsyncOperation,
          child: Stack(
            children:
            [
              if(isPerformingAsyncOperation)...{
                Positioned.fill(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Event is being updated"),
                        CircularProgressIndicator(),
                      ],
                    )
                ),
              },
              Column(
                children: [
                  Flexible(
                      fit: FlexFit.loose,
                      child: MapEventJoinScrollView(widget.mapEventData , widget.serverSportService , _onUserButtonRequestSend , widget.sportRepository)
                  ),
                ],
              ),
            ]
          ),
        )
    );
  }

  Future<void> _onUserButtonRequestSend(UserEventRequestType requestType) async {
    setState(() {
      isPerformingAsyncOperation = true;
    });
    try {
      await widget.onUserButtonRequestSend(requestType);
    } finally {
      if(mounted) {
        setState(() {
          isPerformingAsyncOperation = false;
        });
      }
    }
  }
}
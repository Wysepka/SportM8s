import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/user/application/current_user_provider.dart';
import 'package:sportm8s/shared/feedback/api_error_snackbar.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/features/events/data/events_api.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/events/domain/map_event_data.dart';

class MapEventJoinButton extends StatefulWidget{
  final EventsApi _sportService;
  final MapEventData _mapEventData;
  final void Function(UserEventRequestType request) _onButtonRequestSend;

  const MapEventJoinButton(this._sportService , this._mapEventData , this._onButtonRequestSend, {super.key});

  @override
  State<StatefulWidget> createState() => _MapEventJoinButton();
}

class _MapEventJoinButton extends State<MapEventJoinButton>{

  bool _isSendingDataThroughNetwork = false;

  @override
  void initState() {
    super.initState();
    widget._mapEventData.registerToDataChange(_onEventDataChanged);
  }

  @override
  void didUpdateWidget(covariant MapEventJoinButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget._mapEventData, widget._mapEventData)) {
      oldWidget._mapEventData.unregisterToDataChange(_onEventDataChanged);
      widget._mapEventData.registerToDataChange(_onEventDataChanged);
    }
  }

  @override
  void dispose() {
    widget._mapEventData.unregisterToDataChange(_onEventDataChanged);
    super.dispose();
  }

  /// Polling updates the event in place (participants, capacity, date), so
  /// rebuild to re-derive "already participant", "full" and "past date".
  void _onEventDataChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? child) {
        return ref.watch(currentUserProvider).when(
          skipLoadingOnRefresh: false,
          loading: () => const SizedBox(
            height: 48,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: Text(l10n?.currentUser_LoadFailed ?? "Could not load your account")),
                TextButton(
                  onPressed: () => ref.invalidate(currentUserProvider),
                  child: Text(l10n?.common_Retry ?? "Retry"),
                ),
              ],
            ),
          ),
          data: (currentUser) => _buildButton(currentUser, l10n),
        );
      },
    );
  }

  Widget _buildButton(CurrentUser currentUser, AppLocalizations? l10n) {
    final MapEventData event = widget._mapEventData;
    // Derived from the live event on every build and never cached: joining,
    // leaving or being removed by the creator changes them during a session.
    final bool isCurrentUserCreator = currentUser.isCreatorOf(event);
    final bool alreadyParticipant = currentUser.isParticipantOf(event);
    final bool isEventPastDate = EventUtility.isEventPastDate(event);
    final bool isEventFull = event.capacity.currentParticipants >= event.capacity.maxParticipants;
    final bool blockJoinBecauseFull = !alreadyParticipant && isEventFull;

    String sendingNetworkCurrentUserCreatorText = isCurrentUserCreator ? l10n?.map_Event_Button_Deleting ?? "Deleting..." : l10n?.map_Event_Button_Leaving ?? "Leaving...";
    String notSendingNetworkCurrentUserCreatorText = isCurrentUserCreator ? l10n?.map_Event_Button_Delete ?? "Delete Event" : l10n?.map_Event_Button_Leave ?? "Leave Event";

    String sendingThroughNetworkDisplayText = alreadyParticipant ? sendingNetworkCurrentUserCreatorText : l10n?.map_Event_Button_Joining ?? "Joining...";
    String notSendingThroughNetworkDisplayText = alreadyParticipant ? notSendingNetworkCurrentUserCreatorText : l10n?.map_Event_Button_Join ?? "Join Event";

    String buttonFinalLabelValue = _isSendingDataThroughNetwork ? sendingThroughNetworkDisplayText : notSendingThroughNetworkDisplayText;
    if(blockJoinBecauseFull){
      buttonFinalLabelValue = l10n?.map_Event_Button_Full ?? "Full";
    }
    if(isEventPastDate){
      buttonFinalLabelValue = l10n?.map_Event_Button_PastDate ?? "Past Date";
    }

    return SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        onPressed: (isEventPastDate || _isSendingDataThroughNetwork || blockJoinBecauseFull) ? null :   // null disables & greys out the button
          alreadyParticipant
              ? (isCurrentUserCreator
                  //TODO: after a successful delete, close the screen (widget._onDeleteButtonClicked()).
                  ? () => _sendRequest(
                      () => widget._sportService.deleteSportEvent(event),
                      l10n?.apiAction_DeleteEvent)
                  : () => _sendRequest(
                      () => widget._sportService.leaveSportEvent(event),
                      l10n?.apiAction_LeaveEvent,
                      notifyRequestType: UserEventRequestType.Leave))
              : () => _sendRequest(
                  () => widget._sportService.joinSportEvent(event),
                  l10n?.apiAction_JoinEvent,
                  notifyRequestType: UserEventRequestType.Join),
        label: Text(buttonFinalLabelValue),
        icon: _isSendingDataThroughNetwork ?
          SizedBox(
              height: 28,
              width: 28,
              child: CircularProgressIndicator(),
          ) :
          Icon(
              alreadyParticipant ? Icons.close : Icons.add_circle
          ),
      ),
    );
  }

  /// Runs [request] with the button spinner shown, always resets the spinner
  /// (also when [request] throws), then shows any API error. The parent is
  /// notified on failure too, so a refresh picks up server-side changes
  /// (for example, the event filled up in the meantime).
  Future<void> _sendRequest(
    Future<ApiResult<bool>> Function() request,
    String? failedAction, {
    UserEventRequestType? notifyRequestType,
  }) async {
    setState(() {
      _isSendingDataThroughNetwork = true;
    });
    final ApiResult<bool> result;
    try {
      result = await request();
    } finally {
      if (mounted) {
        setState(() {
          _isSendingDataThroughNetwork = false;
        });
      }
    }
    if (mounted) {
      showApiError(context, result, failedAction: failedAction);
    }
    if (notifyRequestType != null) {
      widget._onButtonRequestSend(notifyRequestType);
    }
  }

}

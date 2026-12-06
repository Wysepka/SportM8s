
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/core/network/api_envelope.dart';
import 'package:sportm8s/core/network/api_error.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/core/network/list_response.dart';
import 'package:sportm8s/features/user/data/user_display_name_id_dto.dart';
import 'package:sportm8s/features/map/domain/osm_marker_data_callbacks.dart';
import 'package:sportm8s/features/map/domain/map_sport_event_marker.dart';
import 'package:sportm8s/core/network/api_client.dart';

import 'package:sportm8s/features/events/domain/map_event_data.dart';

final eventsApiProvider = Provider((ref) {
  final serverService = ref.read(apiClientProvider);
  return EventsApi(serverService);
});

/// Event API surface. Every method returns an [ApiResult] and **never throws**:
/// transport / HTTP / format failures come back as [ErrorResult].
class EventsApi
{
  final LoggerService logger = LoggerService();
  final ApiClient serverService;
  bool isUpdating = false;
  late OSMMarkerDataCallbacks markerData;
  EventsApi(this.serverService);

  /// Returns the fetched events on success (possibly an empty list when the
  /// server genuinely has none), or `null` when the fetch failed. Callers must
  /// treat `null` as "no update" and skip diffing — otherwise a transient
  /// failure would be interpreted as "server has zero events" and wipe every
  /// marker until the next successful poll.
  Future<List<MapSportEventData>?> fetchUpdate() async {
    logger.info("Started Checking Update from EventsApi");
    const int pageSize = 50;

    try {
      var eventsResult = await getSportEventsFromServer(pageSize, "");
      if(eventsResult is OkResultPaginated<List<MapSportEventData>>){
        return eventsResult.data;
      }
      logger.error("fetchUpdate: server returned a non-Ok result, skipping event diff to avoid wiping markers");
      return null;
    } catch (e) {
      // MapSportEventData.fromJson / markerData callbacks may still throw.
      logger.error("fetchUpdate: exception while fetching events: $e");
      return null;
    }
  }

  Future<ApiResult<List<MapSportEventData>>> getSportEventsFromServer(int pageSize ,  String continuationToken) async {
    final List<MapSportEventData> eventsList = [];
    String? token = continuationToken.isEmpty ? null : continuationToken;
    int statusCode = 200;

    do {
      final result = await serverService.request(
        HttpMethod.get,
        "SportMap/getSportEvents",
        query: {
          'pageSize': pageSize.toString(),
          if (token != null) 'continuationToken': token,
        },
      );

      final ApiPayload page;
      switch (result) {
        case ErrorResult<ApiPayload>():
          logger.error("Could not fetch Sport Events | Error: ${result.error.errorMessage}");
          return ErrorResult(error: result.error, statusCode: result.statusCode, correlationID: result.correlationID);
        case OkResult<ApiPayload>():
          page = result.data;
          statusCode = result.statusCode;
        case OkResultPaginated<ApiPayload>():
          page = result.data;
          statusCode = result.statusCode;
      }

      // `null` data = no events (old behaviour). Any other non-list payload is
      // an error: treating it as `[]` would make fetchUpdate wipe every marker.
      final rawEvents = page.data ?? const [];
      if (rawEvents is! List) {
        logger.error("getSportEvents: expected a list of events, got ${rawEvents.runtimeType}");
        return ErrorResult(
          error: ApiError(
            errorCode: ApiErrorCodes.invalidResponse,
            errorMessage: 'Expected a list of events, got ${rawEvents.runtimeType}',
          ),
          statusCode: 0,
        );
      }

      for (int i = 0; i < rawEvents.length; i++) {
        try {
          eventsList.add(MapSportEventData.fromJson(rawEvents[i], markerData));
        } catch (e) {
          // Skip a single malformed event instead of aborting the whole batch.
          logger.error("Skipping malformed sport event at index $i: $e");
        }
      }

      token = page.continuationToken;
    } while (token != null);

    return OkResultPaginated(
        data: eventsList,
        continuationToken: "",
        statusCode: statusCode,
    );
  }

  /// Sends a command-style request whose success payload is (at most) a bool.
  /// A 2xx without a bool payload counts as `true`.
  Future<ApiResult<bool>> _sendCommand(
    HttpMethod method,
    String endpoint,
    String actionLabel, {
    Map<String, dynamic>? body,
  }) async {
    final result = await serverService.request(method, endpoint, body: body);
    if (result is ErrorResult<ApiPayload>) {
      logger.error("Could not $actionLabel | Error: ${result.error.errorMessage}");
    }
    return result.mapData((p) => p.data is bool ? p.data as bool : true);
  }

  Future<ApiResult<bool>> addSportEvent(MapEventData mapEventData) =>
      _sendCommand(HttpMethod.post, "SportMap/addSportEvent", "Create Sport Event",
          body: mapEventData.toCreateJson());

  Future<ApiResult<bool>> joinSportEvent(MapEventData mapEventData) =>
      _sendCommand(HttpMethod.patch, "SportMap/joinSportEvent", "Join Sport Event",
          body: mapEventData.toJson());

  Future<ApiResult<bool>> leaveSportEvent(MapEventData mapEventData) =>
      _sendCommand(HttpMethod.patch, "SportMap/leaveSportEvent", "Leave Sport Event",
          body: mapEventData.toJson());

  Future<ApiResult<bool>> deleteSportEvent(MapEventData mapEventData) async {
    final result = await _sendCommand(
        HttpMethod.delete, "SportMap/deleteSportEvent/${mapEventData.eventID}", "Delete Sport Event",
        body: {'eventID': mapEventData.eventID});
    if (result.success) {
      logger.info("Sport Event with ID:${mapEventData.eventID} deletion went success");
    }
    return result;
  }

  Future<ApiResult<bool>> updateMapEventData(MapEventData mapEventData) =>
      _sendCommand(HttpMethod.patch, "SportMap/updateSportEvent", "Update Sport Event",
          body: mapEventData.toJson());

  Future<ApiResult<bool>> removeParticipantFromEvent(MapEventData mapEventData , String participantID) =>
      _sendCommand(HttpMethod.patch, "SportMap/removeParticipantFromEvent", "Remove Participant From Event",
          body: {
            'eventID': mapEventData.eventID,
            'participantID': participantID,
          });

  //Optimize to send only event ID
  Future<ApiResult<ListResponse<UserDisplayNameIDDTO>>> getMapEventParticipantsDisplayNames(MapEventData mapEventData) async {
    final result = await serverService.request(
      HttpMethod.post,
      "User/getUsersDisplayName",
      body: {
        ...mapEventData.toJson(),
        'participantsIDs': EventUtility.toJson(mapEventData.participantsIDs),
      },
    );
    if (result is ErrorResult<ApiPayload>) {
      logger.error("Could not Retrieve Participants Display Names | Error: ${result.error.errorMessage}");
    }
    return result.mapData((p) {
      final response = ListResponse<dynamic>.fromJson(
        p.data is Map ? Map<String, dynamic>.from(p.data as Map) : const <String, dynamic>{},
        (e) => e,
      );
      return ListResponse<UserDisplayNameIDDTO>(
        items: _parseDisplayNameItems(response.items, mapEventData.participantsIDs.keys.toList()),
        reason: response.reason,
      );
    });
  }

  /// The server sends each participant as `{displayName, id}` (Postgres
  /// backend). An older (Cosmos) backend sent only display-name strings, in
  /// the order of the participant IDs it was given; for those the id is
  /// recovered by index when the counts match, otherwise it is left empty.
  List<UserDisplayNameIDDTO> _parseDisplayNameItems(List<dynamic> items, List<String> participantIDs) {
    final idsMatchByIndex = items.length == participantIDs.length;
    final parsed = <UserDisplayNameIDDTO>[];
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      if (item is Map) {
        parsed.add(UserDisplayNameIDDTO.fromJson(Map<String, dynamic>.from(item)));
      } else if (item is String) {
        parsed.add(UserDisplayNameIDDTO(item, idsMatchByIndex ? participantIDs[i] : ""));
      } else {
        logger.error("getUsersDisplayName: skipping participant item of type ${item.runtimeType}");
      }
    }
    if (items.any((e) => e is String)) {
      logger.error("getUsersDisplayName: server returned display-name strings instead of {displayName, id} "
          "objects (outdated backend?). IDs ${idsMatchByIndex ? 'matched by index' : 'unavailable'}.");
    }
    return parsed;
  }

  /// Server-side creator check. The UI no longer calls this on every tap: it
  /// compares `event.creatorID` with `currentUserProvider` locally instead.
  /// Kept for cases that need the server's answer.
  Future<ApiResult<bool>> getIsCurrentUserEventCreator(String mapEventID) async {
    final result = await serverService.request(
        HttpMethod.get, "SportMap/$mapEventID/isCurrentUserEventCreator");
    if (result is ErrorResult<ApiPayload>) {
      logger.error("Could not check event creator | Error: ${result.error.errorMessage}");
    }
    return result.mapData((p) => p.data is bool ? p.data as bool : false);
  }
}

# SportM8s — Code Map

A directory-oriented index. For behaviour see `ARCHITECTURE.md`; for the API see
`BACKEND_AND_SERVICES.md`. Layout as of the 2026-12-06 folder reorganization.

## Repository root

```
sportm8s/
├── lib/                      # Flutter app source (see below)
├── test/                     # widget_test.dart (default counter scaffold only)
├── docs/                     # this documentation (ARCHITECTURE, CODE_MAP, BACKEND_AND_SERVICES)
├── l10n/                     # app_en.arb (template) + app_pl.arb
├── assets/                   # icons (sport_icons_fixed*, events), logos, splash, text (legal HTML)
├── android/ ios/ web/ macos/ linux/ windows/   # platform runners
├── backend/                  # PLACEHOLDER only — 1-byte files (intended ASP.NET Core + Azure)
├── src/  path/to/            # empty / stray folders
├── configs/                  # flutter_native_splash_full.yaml
├── scripts/                  # build_debug_apk_pc.ps1, build_release_apk_vps.ps1
├── refs/                     # design refs (e.g. calendar screen .pur)
├── notes/  .claude/          # local-only (git-ignored): personal notes, AI-assistant context
├── pubspec.yaml              # deps + assets + launcher-icon config
├── analysis_options.yaml     # flutter_lints
├── l10n.yaml                 # localization codegen config
├── CLAUDE.md                 # project guide: commands, layout rules, conventions (read first)
├── TODO.txt                  # running task list
├── IMPORTANT.txt             # note: `flutter pub run build_runner build` regenerates assets
└── README.md                 # default Flutter template README
```

## `lib/`

```
lib/
├── main.dart                         # bootstrap: logger, FlutterError hook, Firebase, portrait lock, runApp(SportM8sApp)
├── firebase_options.dart             # generated Firebase platform options
├── gen/assets.gen.dart               # flutter_gen typed asset accessors (generated)
│
├── app/
│   ├── sportm8s_app.dart             # SportM8sApp (MaterialApp, theme, l10n, home: AuthGate) + global navigatorKey
│   ├── app_routes.dart               # appRoutes: named-route table
│   └── deep_link_handler.dart        # DeepLinkHandler: '/open-app?mode=…' → /password-reset or /email-verified
│
├── core/                             # must not import features/shared/app/dev
│   ├── config/app_environment.dart   # AppEnvironment: APP_ENV / WORKSTATION, baseUrl, isRunningLocally
│   ├── network/
│   │   ├── api_client.dart           # ApiClient + apiClientProvider + HttpMethod; request() → ApiResult<ApiPayload>
│   │   ├── api_result.dart           # sealed ApiResult<T>: OkResult / OkResultPaginated / ErrorResult (+ mapData)
│   │   ├── api_envelope.dart         # ApiEnvelope.parse / parseError, ApiPayload {data, continuationToken}
│   │   ├── api_error.dart            # ApiError + ApiErrorCodes (client-side negative codes)
│   │   └── list_response.dart        # ListResponse<T>
│   ├── logging/                      # logger_config (LoggerConfig, `log`), logger_service ([WYSPA WORKS] prefix)
│   ├── state_machine/                # StateInstance, StateMachineResolver, StateInstanceWidgetType (generic FSM)
│   ├── location/                     # location_utility (distances, Poland bounds, place names), location_name_utility
│   ├── time/                         # time_utility, calendar_week_day (CalendarWeekDay enum)
│   └── extensions/                   # date_time_formatting (DateTime/TimeOfDay), input_formatters (GreaterThanFormatter)
│
├── shared/                           # may import core only
│   ├── theme/                        # sportm8s_theme (SportM8sColors, SportM8sTheme), text_styles
│   ├── widgets/                      # card_container (CardContainer), input_decoration_factory
│   ├── feedback/api_error_snackbar.dart  # showApiError(context, result) — localized SnackBar for ErrorResult
│   └── l10n/localised_key_value.dart
│
├── dev/random_utility.dart           # test-marker generator; not imported by app code
│
└── features/
    ├── auth/
    │   ├── data/
    │   │   ├── auth_service.dart          # AuthService (FirebaseAuth + Google), AuthResult, authServiceProvider, authStateProvider
    │   │   ├── auth_connection_api.dart   # AuthConnectionApi: /api/auth/connect + /health; authConnectionApiProvider
    │   │   └── auth_connection_type.dart  # APIAuthConnectionType enum + AuthConnectionTypeMapper
    │   ├── domain/reset_password_email_state.dart
    │   └── presentation/
    │       ├── auth_gate.dart             # start screen: resumes a verified session or shows LoginScreen
    │       ├── sign_out_flow.dart         # signOutAndReturnToLogin(context)
    │       ├── screens/                   # login, email_auth, email_verify, email_verified, reset_password, password_reset_success
    │       └── widgets/auth_field_validation_helper.dart  # + AuthFormFieldValidationData, PasswordAPIValidationSession
    │
    ├── aggreements/
    │   ├── data/aggreement_storage.dart   # AggreementStorage (local flags, server-confirmed), aggreementStorageProvider,
    │   │                                  #   AgreementUpdateNotifier / agreementUpdateProvider
    │   ├── domain/aggreement_type.dart    # AggreementType + AggreementTypeCallback
    │   └── presentation/
    │       ├── screens/                   # aggreements_screen (Privacy Policy → Terms gate), privacy_policy_screen
    │       └── widgets/aggreement_widget.dart
    │
    ├── user/
    │   ├── data/
    │   │   ├── user_api.dart              # UserApi + userApiProvider (profile, agreements, getUserID)
    │   │   ├── profile_storage.dart       # ProfileStorage + profileStorageProvider (profile reads/writes, hasConfirmedProfile)
    │   │   └── user_display_name_id_dto.dart
    │   ├── domain/profile_display_property_type.dart
    │   ├── application/current_user_provider.dart  # currentUserProvider, CurrentUser, readCurrentUserOrShowError
    │   └── presentation/
    │       ├── change_display_profile_screen.dart
    │       └── widgets/profile_picture_widget.dart
    │
    ├── events/
    │   ├── domain/
    │   │   ├── map_event_data.dart        # MapEventData, Capacity, Participant, EventDateTimeContainer
    │   │   ├── event_enums.dart           # SportEventType, EventParamType, UserEventRequestType, EventServiceRequestType,
    │   │   │                              #   EventDataTimeType, EventTimeDisplayType
    │   │   └── event_utility.dart         # EventUtility: icons, sort by day, participation, past/join/modify display type
    │   ├── data/events_api.dart           # EventsApi + eventsApiProvider: poll fetch + event CRUD/join/leave
    │   └── presentation/
    │       ├── sport_utility.dart         # SportEventUtils: sport → icon / name / colour
    │       ├── controllers/map_modify_event_controller.dart
    │       ├── validators/map_modify_event_validator.dart
    │       ├── create/                    # map_create_event (MapCreateEventPanel), map_select_event_position, widgets/date_picker
    │       ├── edit/                      # map_edit_event (MapEditEvent), widgets/update + delete buttons
    │       ├── join/                      # map_join_event, map_event_join_scroll_view, widgets/map_event_join_button
    │       └── widgets/                   # map_event_panel_container, map_event_text_field_widget, map_event_participant_widget
    │
    ├── map/
    │   ├── engine/                        # sport_event_engine (10s poll), sport_event_repository (id-diff),
    │   │                                  #   sport_event_controller (change signal), sport_event_calculator (collisions)
    │   ├── domain/                        # map_sport_event_marker (MapSportEventData), osm_marker_data_callbacks,
    │   │                                  #   map_marker_rect, map_callbacks_container, map_enums
    │   ├── state_machine/                 # StateMachineMapResolver + idle / select_point / create_screen / join / edit states
    │   └── presentation/
    │       ├── map_side_view.dart         # the heart — FlutterMap + markers + state machine host
    │       ├── map_side_view_controller.dart, map_view_initializer.dart (MapViewDataContainer), map_animations.dart
    │       ├── markers/                   # map_icon (MapIcon), map_icon_controller, marker_info_row
    │       └── panels/                    # map_view_bottom_panel (+controller), map_location_pin_widget
    │
    ├── calendar/
    │   ├── bloc/                          # CalendarQueryContainerBloc / Event / State (the only Bloc)
    │   ├── domain/                        # calendar_date_range (fromSelectedDate), calendar_bar_date_container,
    │   │                                  #   calendar_static_values, calendar_enums, event_query_candidates (CalendarEventQuery)
    │   └── presentation/                  # calendar_screen + widgets/ (top_bar, week_bar, day_tile, events_sorter,
    │                                      #   events_browser, events_grid, events_tile, overlapping_avatars, text_icon_container)
    │
    └── home/presentation/                 # home_screen (HomeScreen: builds engine, swaps Map/Calendar/Profile), home_drawer
```

## Dependency rules

1. `core/` never imports `features/`, `shared/`, `app/` or `dev/`.
2. `shared/` may import `core/`, never `features/`.
3. `features/<x>/` may import `core/`, `shared/` and other features.
4. `app/` may import anything. Nothing imports `dev/`.

## Where the enums live

| Enum(s) | File |
|---------|------|
| `SportEventType`, `EventParamType`, `UserEventRequestType`, `EventServiceRequestType`, `EventDataTimeType`, `EventTimeDisplayType` | `features/events/domain/event_enums.dart` |
| `MapBodyType`, `MapScreenType`, `MapViewBottomPanelType` | `features/map/domain/map_enums.dart` |
| `CalendarWeekButtonType`, `EventDistanceQueryType` | `features/calendar/domain/calendar_enums.dart` |
| `AggreementType` (+ `AggreementTypeCallback`) | `features/aggreements/domain/aggreement_type.dart` |
| `ProfileDisplayPropertyType` | `features/user/domain/profile_display_property_type.dart` |
| `APIAuthConnectionType` | `features/auth/data/auth_connection_type.dart` |
| `ResetPasswordEmailState` | `features/auth/domain/reset_password_email_state.dart` |
| `CalendarWeekDay` | `core/time/calendar_week_day.dart` |
| `StateInstanceWidgetType` | `core/state_machine/state_instance_widget_type.dart` |

Enum value names are part of the wire format (sent via `.name`), so they stay UpperCamelCase.

## Quick "where do I…?" lookup

| I want to… | Go to |
|------------|-------|
| Change app startup | `lib/main.dart` |
| Add / change a route | `lib/app/app_routes.dart` |
| Change deep-link handling | `lib/app/deep_link_handler.dart` |
| Change the start screen / session resume | `lib/features/auth/presentation/auth_gate.dart` |
| Change the API base URL / env flags | `lib/core/config/app_environment.dart` |
| Change how HTTP requests / errors work | `lib/core/network/api_client.dart`, `api_envelope.dart` |
| Change an event endpoint | `lib/features/events/data/events_api.dart` |
| Change a user/profile/agreement endpoint | `lib/features/user/data/user_api.dart` |
| Change the login handshake (`/api/auth/connect`) | `lib/features/auth/data/auth_connection_api.dart` |
| Show an API error to the user | `showApiError` in `lib/shared/feedback/api_error_snackbar.dart` |
| Get the current backend user | `lib/features/user/application/current_user_provider.dart` |
| Find an enum | see "Where the enums live" above |
| Change how events load / the poll loop | `lib/features/map/engine/sport_event_engine.dart` |
| Change marker rendering / info panel | `lib/features/map/presentation/markers/map_icon.dart` |
| Change marker collision behaviour | `lib/features/map/engine/sport_event_calculator.dart` |
| Change create/edit/join event forms | `lib/features/events/presentation/{create,edit,join}/` |
| Change map navigation flow (which screen opens when) | `lib/features/map/state_machine/` |
| Change calendar filters | `lib/features/calendar/bloc/` + `domain/event_query_candidates.dart` + `presentation/widgets/calendar_events_sorter.dart` |
| Change the drawer / Map-Calendar-Profile switch | `lib/features/home/presentation/` |
| Change colors / theme | `lib/shared/theme/sportm8s_theme.dart` |
| Add a translated string | `l10n/app_en.arb` **and** `l10n/app_pl.arb` |
| Distance / location math | `lib/core/location/location_utility.dart` |
| Sport type ↔ icon/name/color | `lib/features/events/presentation/sport_utility.dart` |

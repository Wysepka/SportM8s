# SportM8s — Code Map

A directory-oriented index. For behaviour see `ARCHITECTURE.md`; for the API see
`BACKEND_AND_SERVICES.md`. Up to date with the UI/UX rework of December 2026.

## Repository root

```
sportm8s/
├── lib/                      # Flutter app source (see below)
├── test/                     # features/ (widget + unit tests per feature), widget_test.dart (failing default scaffold)
├── docs/                     # this documentation (ARCHITECTURE, CODE_MAP, BACKEND_AND_SERVICES)
├── l10n/                     # app_en.arb (template) + app_pl.arb
├── assets/                   # icons/svg (sport_icons, events), illustrations (SVG), logos, splash, text (legal HTML)
├── android/ ios/ web/ macos/ linux/ windows/   # platform runners
├── backend/                  # PLACEHOLDER only — 1-byte files (intended ASP.NET Core + Azure)
├── src/                      # empty folder
├── configs/                  # flutter_native_splash_full.yaml
├── scripts/                  # build_debug_apk_pc.ps1, build_release_apk_vps.ps1
├── refs/                     # not bundled: design refs (calendar screen .pur), old_assets/ (unused logo artwork)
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
│   ├── state_machine/                # StateInstance, StateMachineResolver (generic FSM)
│   ├── location/                     # location_utility (user location, distances, Poland bounds, place names),
│   │                                 #   location_providers (currentPositionProvider, placeNameProvider), location_name_utility,
│   │                                 #   place_search_api (PlaceSearchApi, PlaceSuggestion: search by street / POI name)
│   ├── time/                         # time_utility, calendar_week_day (CalendarWeekDay enum)
│   └── extensions/                   # date_time_formatting (DateTime/TimeOfDay), input_formatters (GreaterThanFormatter)
│
├── shared/                           # may import core only
│   ├── theme/                        # sportm8s_theme (SportM8sColors, SportM8sTheme),
│   │                                 #   sportm8s_tokens (SportM8sRadius, SportM8sMotion)
│   ├── animations/                   # fade_slide_in (FadeSlideIn, .staggered), pressable_scale, pulse
│   ├── widgets/                      # card_container, blocking_overlay, empty_state, info_chip, capacity_bar,
│   │                                 #   brand_title (BrandTitle, BrandWordmark)
│   ├── feedback/
│   │   ├── api_error_snackbar.dart   # showApiError(context, result), apiErrorMessage(l10n, result)
│   │   └── confirm_dialog.dart       # showConfirmDialog(…) → bool
│   └── l10n/                         # localised_key_value, relative_day_label ("Today", "Tomorrow", …)
│
├── dev/random_utility.dart           # test-marker generator; not imported by app code
│
└── features/
    ├── auth/
    │   ├── data/
    │   │   ├── auth_service.dart          # AuthService (FirebaseAuth + Google), AuthResult, AuthErrorCodes,
    │   │   │                              #   authServiceProvider, authStateProvider
    │   │   ├── auth_connection_api.dart   # AuthConnectionApi: /api/auth/connect; authConnectionApiProvider
    │   │   └── auth_connection_type.dart  # APIAuthConnectionType enum + AuthConnectionTypeMapper
    │   └── presentation/
    │       ├── auth_gate.dart             # start screen: resumes a verified session or shows LoginScreen
    │       ├── sign_out_flow.dart         # signOutAndReturnToLogin(context, {confirm})
    │       ├── auth_error_message.dart    # authErrorMessage (error code → localized text), showAuthMessage
    │       ├── screens/                   # login, email_auth, email_verify, email_verified, reset_password, password_reset_success
    │       └── widgets/                   # auth_scaffold (AuthScaffold, AuthLoadingScreen, AuthBrandMark, AuthStatusIcon,
    │                                      #   AuthPrimaryButton, AuthSwitchLine), auth_text_fields, auth_field_validation_helper
    │
    ├── aggreements/
    │   ├── application/pending_aggreements_provider.dart  # pendingAggreementsProvider: what is left to accept, accept()
    │   ├── data/aggreement_storage.dart   # AggreementStorage (per-account local flags), aggreementStorageProvider
    │   ├── domain/aggreement_type.dart    # AggreementType (storageKey, AggreementType.required)
    │   └── presentation/
    │       ├── screens/aggreements_screen.dart    # shows pending documents one by one, then profile / map
    │       └── widgets/aggreement_widget.dart     # one document: reading progress + consent panel
    │
    ├── user/
    │   ├── data/
    │   │   ├── user_api.dart              # UserApi + userApiProvider (profile, agreements, getUserID)
    │   │   ├── profile_storage.dart       # ProfileStorage + profileStorageProvider (per-account "profile confirmed" flag)
    │   │   └── user_display_name_id_dto.dart
    │   ├── domain/                        # user_profile (UserProfile), profile_display_property_type
    │   ├── application/
    │   │   ├── current_user_provider.dart   # currentUserProvider, CurrentUser, CurrentUserLoadException, readCurrentUserOrShowError
    │   │   ├── user_profile_provider.dart   # userProfileProvider: load once, save()
    │   │   └── user_avatar_provider.dart    # userAvatarUrlProvider: avatar URL per user ID
    │   └── presentation/
    │       ├── change_display_profile_screen.dart  # after sign-in, or the Profile tab (embedded: true)
    │       └── widgets/profile_picture_widget.dart
    │
    ├── events/
    │   ├── domain/
    │   │   ├── map_event_data.dart        # MapEventData, Capacity, Participant (+ unused EventDateTimeContainer)
    │   │   ├── event_enums.dart           # SportEventType, EventParamType, UserEventRequestType, EventServiceRequestType,
    │   │   │                              #   EventDataTimeType, EventTimeDisplayType
    │   │   └── event_utility.dart         # EventUtility: param icons, event start, past check, past/join/modify display type
    │   ├── data/events_api.dart           # EventsApi + eventsApiProvider: poll fetch + event CRUD/join/leave
    │   └── presentation/
    │       ├── sport_utility.dart         # SportEventUtils: sport → icon / name / colour
    │       ├── controllers/map_modify_event_controller.dart
    │       ├── validators/map_modify_event_validator.dart
    │       ├── preview/event_preview_sheet.dart  # showEventPreviewSheet: quick look after a marker tap
    │       ├── create/                    # map_create_event (MapCreateEventPanel), map_select_event_position,
    │       │                              #   widgets/date_picker, widgets/place_search_field
    │       ├── edit/                      # map_edit_event (MapEditEvent), widgets/update + delete buttons
    │       ├── join/                      # map_join_event, map_event_join_scroll_view, widgets/map_event_join_button
    │       └── widgets/                   # sport_badge, event_hero_header, event_participants_section, sport_type_picker,
    │                                      #   max_participants_field, map_event_panel_container, map_event_text_field_widget,
    │                                      #   map_event_participant_widget, event_place_section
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
    │       ├── markers/                   # map_icon (MapIcon: label + badge + pointer), map_icon_controller
    │       └── panels/                    # map_view_bottom_panel ("Create event" pill, + controller),
    │                                      #   map_location_pin_widget ("my location" button),
    │                                      #   map_attribution_label (map copyright, opens credits)
    │
    ├── credits/
    │   ├── domain/                        # credit_links (CreditLinks)
    │   └── presentation/                  # credits_screen (support link, map, package licenses)
    │
    ├── calendar/
    │   ├── bloc/                          # CalendarQueryContainerBloc / Event / State (the only Bloc)
    │   ├── domain/                        # calendar_sections (CalendarSections, CalendarDay), calendar_enums,
    │   │                                  #   event_query_candidates (CalendarEventQuery)
    │   └── presentation/                  # calendar_screen + widgets/ (week_bar, day_tile, events_sorter,
    │                                      #   events_browser, events_tile, overlapping_avatars)
    │
    └── home/presentation/                 # home_screen (HomeScreen: builds engine, bottom NavigationBar with
                                           #   Map/Calendar/Profile), account_sheet (AccountAvatarButton, sign out)
```

## `test/`

```
test/
├── widget_test.dart                                 # default counter scaffold, fails (never adapted to the app)
└── features/
    ├── aggreements/aggreements_screen_test.dart
    ├── auth/auth_screens_test.dart                  # all auth screens, validators, ProfileStorage flags
    ├── calendar/calendar_screen_test.dart           # CalendarSections, CalendarEventQuery, CalendarScreen
    ├── credits/credits_screen_test.dart             # CreditsScreen, MapAttributionLabel, sport / event icons
    └── user/profile_screen_test.dart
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
| `EventDistanceQueryType` | `features/calendar/domain/calendar_enums.dart` |
| `AggreementType` | `features/aggreements/domain/aggreement_type.dart` |
| `ProfileDisplayPropertyType` | `features/user/domain/profile_display_property_type.dart` |
| `APIAuthConnectionType` | `features/auth/data/auth_connection_type.dart` |
| `CalendarWeekDay` | `core/time/calendar_week_day.dart` |

Enum value names are part of the wire format (sent via `.name`), so they stay UpperCamelCase.

## Quick "where do I…?" lookup

| I want to… | Go to |
|------------|-------|
| Change app startup | `lib/main.dart` |
| Add / change a route | `lib/app/app_routes.dart` |
| Change deep-link handling | `lib/app/deep_link_handler.dart` |
| Change the start screen / session resume | `lib/features/auth/presentation/auth_gate.dart` |
| Change the look of the auth screens | `lib/features/auth/presentation/widgets/auth_scaffold.dart` |
| Change a sign-in error text | `lib/features/auth/presentation/auth_error_message.dart` |
| Change which agreements are required | `AggreementType.required` in `lib/features/aggreements/domain/aggreement_type.dart` |
| Change a legal text | `assets/text/` (file per language, chosen in `aggreement_widget.dart`) |
| Change the API base URL / env flags | `lib/core/config/app_environment.dart` |
| Change how HTTP requests / errors work | `lib/core/network/api_client.dart`, `api_envelope.dart` |
| Change an event endpoint | `lib/features/events/data/events_api.dart` |
| Change a user/profile/agreement endpoint | `lib/features/user/data/user_api.dart` |
| Change the login handshake (`/api/auth/connect`) | `lib/features/auth/data/auth_connection_api.dart` |
| Show an API error to the user | `showApiError` in `lib/shared/feedback/api_error_snackbar.dart` |
| Ask for confirmation | `showConfirmDialog` in `lib/shared/feedback/confirm_dialog.dart` |
| Block the screen during a request | `lib/shared/widgets/blocking_overlay.dart` |
| Show an empty or error state | `lib/shared/widgets/empty_state.dart` |
| Get the current backend user | `lib/features/user/application/current_user_provider.dart` |
| Read / save the user's profile | `lib/features/user/application/user_profile_provider.dart` |
| Get the user's position or a place name | `lib/core/location/location_providers.dart` |
| Change the street / place search | `lib/core/location/place_search_api.dart` |
| Find an enum | see "Where the enums live" above |
| Change how events load / the poll loop | `lib/features/map/engine/sport_event_engine.dart` |
| Change marker rendering | `lib/features/map/presentation/markers/map_icon.dart` |
| Change the sheet shown after a marker tap | `lib/features/events/presentation/preview/event_preview_sheet.dart` |
| Change marker collision behaviour | `lib/features/map/engine/sport_event_calculator.dart` |
| Change create/edit/join event forms | `lib/features/events/presentation/{create,edit,join}/` |
| Change map navigation flow (which screen opens when) | `lib/features/map/state_machine/` |
| Change calendar filters | `lib/features/calendar/bloc/` + `domain/event_query_candidates.dart` + `presentation/widgets/calendar_events_sorter.dart` |
| Change the calendar's sections / grouping | `lib/features/calendar/domain/calendar_sections.dart` |
| Change the bottom navigation / tabs | `lib/features/home/presentation/home_screen.dart` |
| Change the account sheet | `lib/features/home/presentation/account_sheet.dart` |
| Change the support link / map credit links | `lib/features/credits/domain/credit_links.dart` |
| Change colors / theme | `lib/shared/theme/sportm8s_theme.dart` |
| Change corner radii / animation timing | `lib/shared/theme/sportm8s_tokens.dart` |
| Add a translated string | `l10n/app_en.arb` **and** `l10n/app_pl.arb` |
| Distance / location math | `lib/core/location/location_utility.dart` |
| Sport type ↔ icon/name/color | `lib/features/events/presentation/sport_utility.dart` |

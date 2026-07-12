# SportM8s — Code Map

A directory-oriented index. For behaviour see `ARCHITECTURE.md`; for the API see
`BACKEND_AND_SERVICES.md`.

## Repository root

```
sportm8s/
├── lib/                      # Flutter app source (see below)
├── l10n/                     # app_en.arb (template) + app_pl.arb
├── assets/                   # icons (sport_icons_fixed*, events), logos, splash, text (legal HTML)
├── android/ ios/ web/ macos/ linux/ windows/   # platform runners
├── backend/                  # PLACEHOLDER only — 1-byte files (intended ASP.NET Core + Azure)
├── src/                      # empty
├── dataconnect*/             # UNUSED Firebase Data Connect boilerplate
├── configs/                  # flutter_native_splash_full.yaml
├── scripts/                  # build_debug_apk_pc.ps1, build_release_apk_vps.ps1
├── refs/                     # design refs (e.g. calendar screen .pur)
├── test/                     # widget_test.dart (default scaffold only)
├── pubspec.yaml              # deps + assets + launcher-icon config
├── analysis_options.yaml     # flutter_lints
├── l10n.yaml                 # localization codegen config
├── firebase.json .firebaserc firebase_options (in lib)  # Firebase config
├── TODO.txt                  # running task list (source of truth for open work)
├── IMPORTANT.txt             # note: `flutter pub run build_runner build` regenerates assets
└── README.md                 # default Flutter template README
```

## `lib/` — feature-folder layout

```
lib/
├── main.dart                         # entry: Firebase init, deep links, MaterialApp, routes, auth gate
├── app_consts.dart                   # AppConsts.IS_RUNNING_ON_LOCAL_SERVER / IS_PRODUCTION flags
├── firebase_options.dart             # generated Firebase platform options
│
├── bloc/
│   └── calendar_sorter/              # the ONLY Bloc in the app (calendar filters)
│       ├── calendar_query_container_bloc.dart
│       ├── calendar_query_container_event.dart
│       └── calendar_query_container_state.dart
│
├── calendar/                         # Calendar feature (Bloc-driven)
│   ├── calendar_screen.dart
│   ├── container/                    # calendar_static_values, calendar_date_range
│   └── widgets/                      # top_bar, week_bar, events_sorter, events_browser,
│                                     #   events_grid, events_tile, day_tile,
│                                     #   overlapping_avatars, text_icon_container
│
├── events/                           # Create / Edit / Join event screens
│   ├── map_create_event.dart         # MapCreateEventPanel (form)
│   ├── map_edit_event.dart           # MapEditEvent (form + participants list + delete)
│   ├── map_join_event.dart           # MapJoinEvent (join/leave)
│   ├── map_select_event_position.dart# full-screen position picker
│   ├── map_event_join_scroll_view.dart
│   ├── map_event_top_panel.dart / map_event_widget_container.dart
│   ├── controllers/map_modify_event_controller.dart   # ChangeNotifier for the forms
│   ├── helpers/map_modify_event_validator.dart
│   └── widgets/                      # text_field, date_picker, join/update/delete buttons,
│                                     #   participant_widget
│
├── features/auth/                    # cleanest layering in the repo
│   ├── domain/auth_state.dart
│   └── presentation/
│       ├── screens/                  # login, email_auth, email_sign_in/up, email_verify(ed),
│       │                             #   reset_password(+success), aggreements, consent,
│       │                             #   privacy_policy, terms_of_service, end_user_license,
│       │                             #   loading, home_page, auth_selection
│       └── widgets/                  # aggreement_widget, login_button, profile_picture_widget
│
├── map/                              # largest, most coupled package
│   ├── map_root_screen.dart          # builds engine+repo; swaps Map/Calendar/Profile body
│   ├── map_root_drawer.dart
│   ├── map_side_view.dart            # the heart — FlutterMap + markers + state machine host
│   ├── map_side_view_controller.dart
│   ├── engine/                       # sport_event_engine, _repository, _controller, _calculator
│   ├── icon/                         # map_icon, map_icon_controller, marker_info_row, map_icon_create_event
│   ├── models/                       # map_event_data, map_sport_event_marker, map_marker_rect
│   ├── panels/                       # map_view_bottom_panel(+controller), map_location_pin_widget
│   ├── containers/                   # map_callbacks_container, map_event_panel_container
│   ├── helpers/map_animations.dart
│   └── initializers/map_view_initializer.dart   # MapViewDataContainer + user-location/style init
│
├── state_machine/                    # hand-rolled graph FSM for map navigation
│   ├── state_instance.dart
│   ├── state_machine_resolver.dart
│   └── map/                          # resolver + idle/select_point/create_screen/join/edit states
│
├── services/                         # REST API surface (see BACKEND_AND_SERVICES.md)
│   ├── server_service.dart           # base client, auth, generic verbs, Cosmos pagination
│   ├── server_sport_service.dart     # event CRUD + join/leave + participants
│   └── server_user_service.dart      # profile + agreements
│
├── dto/                              # api_result (sealed Ok/Error/Paginated), api_error,
│                                     #   list_response, user_display_name_id_dto, sport_event_dto(stub)
│
├── core/
│   ├── config/                       # auth_config (Azure B2C, legacy), firebase_config
│   ├── enums/enums_container.dart    # CENTRAL enum registry
│   ├── services/                     # auth_service, storage_service
│   ├── utility/                      # event_, location_, sport_, time_, auth_, location_name_, random_
│   ├── extensions/                   # string_extensions, formatters_extensions
│   ├── models/                       # server_response, cosmos_response, cosmos_result
│   ├── network/http_client.dart      # empty stub
│   ├── styles/map_event_widget_text_style.dart
│   ├── logger/                       # logger_config, logger_service ([WYSPA WORKS] prefix)
│   ├── platform/platform_service.dart
│   └── containers/localised_key_value.dart
│
├── shared/widgets/                   # auth_field_validation_helper, input_decoration_factory,
│                                     #   platform_aware_widget
│
├── profile/views/change_display_profile_screen.dart
│
├── graphics/                         # sportm8s_themes, color_palette
└── gen/assets.gen.dart               # flutter_gen typed asset accessors
```

## Quick "where do I…?" lookup

| I want to… | Go to |
|------------|-------|
| Change app startup / routes / auth gate | `lib/main.dart` |
| Add/find an enum | `lib/core/enums/enums_container.dart` |
| Change how events load / the poll loop | `lib/map/engine/sport_event_engine.dart` |
| Change a server endpoint / request | `lib/services/*` |
| Change marker rendering / info panel | `lib/map/icon/map_icon.dart` |
| Change marker collision behaviour | `lib/map/engine/sport_event_calculator.dart` |
| Change create/edit/join event forms | `lib/events/*` |
| Change map navigation flow (which screen opens when) | `lib/state_machine/map/*` |
| Change calendar filters | `lib/bloc/calendar_sorter/*` + `lib/calendar/widgets/calendar_events_sorter.dart` |
| Change colors / theme | `lib/graphics/sportm8s_themes.dart` |
| Add a translated string | `l10n/app_en.arb` **and** `l10n/app_pl.arb` |
| Distance / location math | `lib/core/utility/location_utility.dart` |
| Sport type ↔ icon/name/color | `lib/core/utility/sport_utility.dart` |
```
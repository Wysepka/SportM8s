# SportM8s — Architecture

A deep dive into how the app is put together. For a file-by-file listing see `CODE_MAP.md`;
for the network layer see `BACKEND_AND_SERVICES.md`.

## 1. App entry & bootstrap (`lib/main.dart`)

`main()` is async and, in order:
1. `WidgetsFlutterBinding.ensureInitialized()`
2. `LoggerConfig.initialize(isDevelopment: !dart.vm.product)` — logging up first
3. Hooks `FlutterError.onError` → routes framework errors to the logger
4. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` (`lib/firebase_options.dart`)
5. Locks orientation to portrait
6. Runs `ProviderScope(child: MyApp())` — the Riverpod root

`MyApp` (a `ConsumerStatefulWidget`):
- **Deep links** via `app_links` (`_initDeepLinks`/`_handleUri`): path `/open-app?mode=resetPassword` → `/password-reset`, else → `/email-verified`. Uses a global `navigatorKey`.
- Builds `MaterialApp` with `theme: SportM8sTheme.dark()`, a named-route table, and localization delegates (`en`, `pl`).
- **Auth gate:** `home` watches `authStateProvider` (Riverpod `StreamProvider<User?>`) and `.when(loading/error/data)` — on `data` it shows `LoginScreen`. Forward navigation is manual per flow, not auto-routed by auth state.

**Named routes:** `/login`, `/home`, `/email-signin`, `/email-signup`, `/aggreements`,
`/change-profile-screen`, `/map-root-screen`, `/email-verify`, `/email-verified`, `/password-reset`.

## 2. State management (four coexisting mechanisms)

This is the most important thing to understand about the codebase — **four** approaches are
used side by side. When editing a feature, follow whatever it already uses.

### Riverpod — dependency injection + auth stream
- `authServiceProvider` / `authStateProvider` — `AuthService` and the `StreamProvider<User?>` of Firebase auth changes (`lib/core/services/auth_service.dart`)
- `serverServiceProvider` — builds an `IOClient` (dev-only bad-cert callback) wrapping `ServerService` (`lib/services/server_service.dart`)
- `serverSportServiceProvider`, `serverUserServiceProvider`
- `sportEventController` (`lib/map/engine/sport_event_controller.dart`)
- `storageServiceInitializerProvider` (`FutureProvider`) + `agreementUpdateProvider` (`lib/core/services/storage_service.dart`)

### Bloc — calendar filtering only (`lib/bloc/calendar_sorter/`)
- `CalendarQueryContainerBloc extends Bloc<Event, State>` — re-emits updated immutable state on each event
- Events: `CalendarSportEventChangedEvent`, `CalendarEventDistanceChangedEvent`, `CalendarEventDateRangeChanged`
- State: `queriedSportEventType`, `queriedEventDistanceType`, `barDateContainer`
- Provided in `CalendarScreen` via `BlocProvider`; dispatched from `calendar_events_sorter.dart`

### Hand-rolled state machine — map navigation flows (see §3)

### `ChangeNotifier` controllers — informal fourth layer
`SportEventController`, `MapSideViewController`, `MapViewDataContainer`, `MapIconController`,
`MapModifyEventController` — manual `addListener` / `notifyListeners` / `setState`.

## 3. The map state machine (`lib/state_machine/`)

A classic **State pattern / graph FSM**, implemented by hand.

- **`state_instance.dart`** — abstract `StateInstance` holds `List<StateInstance> _connections`
  (allowed transitions), a resolver ref, and abstract `onEntered`/`onExited(context)`.
  `registerConnection()` adds an edge; `goToState(Type, context)` finds a connected state of
  that runtime type, runs `onExited` on current + `onEntered` on target.
- **`state_machine_resolver.dart`** — `StateMachineResolver` tracks `currentState`, exposes
  `goToState(Type, context)`, `enterDefaultState()`, `isCurrentStateActive(Type)`.
- **`state_machine_map_resolver.dart`** — concrete resolver. `init()` instantiates the five map
  states, wires edges, and enters idle. Constructed with `SportEventEngine`,
  `MapCallbacksContainer`, `MapSideViewController`, `MapViewDataContainer`.

**Transition graph:**
```
Idle ──► SelectPoint ──► CreateEventScreen
  │  ◄───────┘   ◄───────────┘        (reverse edges back to Idle / SelectPoint)
  ├──► JoinEvent ──► Idle
  └──► EditEvent ──► Idle
```

Map states (`lib/state_machine/map/`):
- `state_instance_map_idle.dart` — resting state, map interactive (no-op enter/exit)
- `state_instance_map_create_event_select_point.dart` — sets `MapScreenType.MapSelectEventPosition`, pushes `MapSelectEventPosition`; `goToNextState()` → create-event screen
- `state_instance_map_create_event_screen.dart` — pushes `MapCreateEventPanel`; on apply runs the create callback and pops two routes
- `state_instance_map_join_event.dart` — pushes `MapJoinEvent`; localizes app-bar title by past/join type; refreshes engine after user actions
- `state_instance_map_edit_event.dart` — pushes `MapEditEvent`; `onDeletedEvent` → back to idle + engine update

Transitions are driven from `map_side_view.dart`, e.g.
`_stateMachineResolver.goToState(StateInstanceMapCreateEventSelectPoint, context)`.

## 4. Map feature (`lib/map/`) — the core & largest package

### Composition
- **`map_root_screen.dart`** — builds `MainSportEventRepository` + `SportEventEngine` (reads `serverServiceProvider`). Holds `MapRootDrawer` and swaps body Map/Calendar/Profile via `MapBodyType`.
- **`map_root_drawer.dart`** — drawer with Map/Calendar/Profile buttons.
- **`map_side_view.dart`** — the heart. `MapSideView` (Stateful + `TickerProviderStateMixin`) hosts `FlutterMap` with a `VectorTileLayer` (custom style) + `MarkerLayer`. On `initState`: builds marker callbacks, subscribes to the engine, `engine.initialize()`, rebuilds markers, async map-data init, `MapAnimations`, `MapCallbacksContainer`, and creates + inits the `StateMachineMapResolver`. Implements `_applyCreateEvent`/`_applyJoinEvent`/`_applyEditEvent` (call sport service → show blocking overlay via `EventServiceRequestType` → return to idle → `engine.update()`). Computes marker sizes from a zoom multiplier, recomputes marker rects post-frame for collision, and on marker tap (`_onMapIconClicked`) checks `getIsCurrentUserEventCreator` to route to Edit vs Join.
- **`map_side_view_controller.dart`** — `ChangeNotifier` holding `MapScreenType` + the shared `MapViewDataContainer`.

### Engine (`lib/map/engine/`)
- **`sport_event_engine.dart`** — orchestrates repository + controller + calculator + `ServerSportService`. `initialize()` starts `Timer.periodic(10s)` → `update()`. `update()` fetches events, id-diffs into the repository, and fires `eventController.onSportEventChanged()` if anything changed. `updateRects()`/`updateRectsNoAddition()` recompute panel collisions vs visible bounds.
- **`sport_event_repository.dart`** — `SportEventRepository` (abstract) + `MainSportEventRepository`. In-memory list of `MapSportEventData`; `updateSportEvents()` does an **id-based diff** (add new, delete missing, update matching in place). Exposes `getOSMMarkers()`, tracks `MapMarkerRect`s per icon, resolves icons/events by id, `rebuildMarkers()`.
- **`sport_event_controller.dart`** — `ChangeNotifier` change signal (`onSportEventChanged` → `notifyListeners`).
- **`sport_event_calculator.dart`** — pure geometry. `returnSportEventsRectsColliding()` pairwise overlap/containment tests (on-screen markers only); `toggleCollisionProperties()` sets each icon's `isColliding` flag so overlapping panels hide.

### Icons (`lib/map/icon/`)
- **`map_icon.dart`** — `MapIcon` renders a sport icon + styled info panel (name, description, participants `current/max`, sport type, date, time via `MarkerInfoRow`). `IgnorePointer`/`Opacity` hide the panel when colliding or in select-position mode. `measurePanel()` reports the panel's global `Rect` via `onPanelGeometryChanged` for collision math.
- Also: `map_icon_controller.dart` (colliding/rendered flags), `marker_info_row.dart`, `map_icon_create_event.dart`.

### Models (`lib/map/models/`)
- **`map_event_data.dart`** — `MapEventData` (mutable core event: name, description, `SportEventType`, `LatLng position`, `Capacity`, `eventID`, `creatorID`, `Map<String,Participant> participantsIDs`, `eventStartDate`, `eventDuration`); `update()` does field-level change detection + subscriber callbacks. Also `Capacity`, `Participant`, `EventDateTimeContainer`.
- **`map_sport_event_marker.dart`** — `MapSportEventData` pairs a `flutter_map` `Marker` with a `MapEventData`; `fromJson()` parses server JSON and builds the marker widget via callback.
- **`map_marker_rect.dart`** — icon id + `Rect` + `MapIcon` (for collision).

### Panels / helpers / initializers / containers
- `panels/map_view_bottom_panel.dart` (+controller) — create-event bottom panel
- `panels/map_location_pin_widget.dart` — center pin
- `helpers/map_animations.dart` — map camera animation
- `initializers/map_view_initializer.dart` — `MapViewDataContainer` (`ChangeNotifier`: position/zoom/rotation/style) + `MapViewInitializer` (loads user location via geolocator; reads vector style from `https://maps.sportm8s.app/styles/sportm8s-dark/style.json`)
- `containers/map_callbacks_container.dart`, `containers/map_event_panel_container.dart` — bundle callbacks + shared panel chrome

### Marker / event data flow (end to end)
```
10s poll timer (SportEventEngine)
  → ServerSportService.fetchUpdate()   (paginated GET, loops on continuation token)
  → MainSportEventRepository id-diff
  → MapSportEventData.fromJson builds markers
  → SportEventController.notifyListeners()
  → MapSideView.setState re-reads getOSMMarkers()
  → post-frame: each MapIcon measures its panel Rect
  → SportEventCalculator flags collisions → overlapping panels hide
Tap a marker → getIsCurrentUserEventCreator → state machine → Join or Edit
```

## 5. Events feature (`lib/events/`)

- **`map_create_event.dart`** — `MapCreateEventPanel`: form (name, description, max participants, sport-type dropdown, date/time picker) backed by `MapModifyEventController`; validates via `MapModifyEventValidator`; builds a `MapEventData` with placeholder `LatLng(0,0)` (real position injected later in `MapSideView`); calls `onApplyClicked`.
- **`map_edit_event.dart`** — `MapEditEvent` (`ConsumerStatefulWidget`): pre-fills the controller from the event; same fields **plus a participants list** (`FutureBuilder` → `getMapEventParticipantsDisplayNames`, each row a `MapEventParticipantWidget` with remove); update button (`updateMapEventData`) + delete button (`deleteSportEvent`). Reads `serverSportServiceProvider`.
- **`map_join_event.dart`** — `MapJoinEvent`: shows the event in `map_event_join_scroll_view.dart` with join/leave buttons; wraps requests in a blocking overlay.
- **`map_select_event_position.dart`** — full-screen map to pick event coordinates.
- **`controllers/map_modify_event_controller.dart`** — `ChangeNotifier` holding all text controllers, focus nodes, selection flags, current values; `initWithMapEventData()` seeds it for editing.
- **`helpers/map_modify_event_validator.dart`** — validation (missing data, max-participants rules).
- **`widgets/`** — `map_event_text_field_widget.dart`, `map_create_event_date_picker.dart`, `map_event_join_button.dart`, `map_event_update_button.dart`, `map_event_delete_button.dart`, `map_event_participant_widget.dart`.
- Shared chrome: `map_event_top_panel.dart`, `map_event_widget_container.dart`.

## 6. Auth feature (`lib/features/auth/`)

Cleaner layering than the rest: `domain/auth_state.dart`, `presentation/screens/`, `presentation/widgets/`.

- **`login_screen.dart`** — logo + "Sign in with Email" (`/email-signin`), "Sign Up with Email" (`/email-signup`), "Continue with Google". Google flow: `authService.signInWithGoogle()` → `serverService.connectToServer(Login)` → `/aggreements`.
- **`email_auth_screen.dart`** — `EmailAuthScreen(authConnectionType: Login|Signup)`. Validates via `AuthFieldValidationHelper`; Firebase sign-in/up; `connectToBackendServer(...)`; routes to `/aggreements` if verified else `/email-verify`; login mode also offers `ResetPasswordScreen`.
- Screens: `email_sign_in_screen`, `email_sign_up_screen`, `email_verify_screen`, `email_verified_screen`, `reset_password_screen`, `password_reset_success_screen`, `loading_screen`, `home_page`, `auth_selection_screen`.
- **Agreements/consent flow:** `aggreements_screen.dart` sequentially gates on Privacy Policy → Terms of Service via `StorageService` (local + server), loading localized HTML from `assets/text/` (PL/EN) rendered with `flutter_html`; on completion → `/change-profile-screen`. Doc screens: `privacy_policy_screen`, `terms_of_service_screen`, `end_user_license_screen`, `consent_for_data_collection_screen`. Widgets: `aggreement_widget`, `login_button`, `profile_picture_widget`.
- **`lib/core/services/auth_service.dart`** — `AuthService` over FirebaseAuth + GoogleSignIn: `signInWithGoogle`, `signInWithEmailPassword`, `signUpWithEmailPassword` (verification email `ActionCodeSettings` url `https://auth.sportm8s.app/auth/verified`), `signOut`, `hasUserVerifiedEmail`, `sendPasswordResetEmail`, error-code→message mappers, `connectToBackendServer()` (POSTs Firebase ID token to `/api/auth/connect`). Exposes `AuthResult`.

> `lib/core/config/auth_config.dart` holds **Azure AD B2C** constants — legacy/unused. `firebase_config.dart` holds the Google web client id.

## 7. Calendar feature (`lib/calendar/`)

- **`calendar_screen.dart`** — `CalendarScreen(sportEventEngine)` wraps everything in `BlocProvider<CalendarQueryContainerBloc>`; lays out `CalendarTopBar`, `CalendarWeekBar`, `CalendarEventsSorter`, and expanded `CalendarEventsBrowser`. Tapping a tile checks creator status → `MapEditEvent` (creator, not past) or `MapJoinEvent`.
- **Widgets:** `calendar_top_bar`, `calendar_week_bar` (`CalendarBarDateContainer`), `calendar_events_sorter` (sport-type + distance dropdowns → bloc events), `calendar_events_browser` → `calendar_events_grid` → `calendar_events_tile`, `calendar_day_tile`, `calendar_overlapping_avatars`, `calendar_text_icon_container`.
- **Containers:** `calendar_static_values`, `calendar_date_range`.
- Filtering lives in `EventUtility.getEventDateTimeContainerQueried` (applies sport-type, distance, date-range `MapEventDataQueryCandidate`s against the bloc state).

## 8. Theming & graphics (`lib/graphics/`)

- **`sportm8s_themes.dart`** — `SportM8sColors` brand palette (navy `primary #0F1C2E`, surface `#18283A`, sport-orange `accent #FF8C1A`, state colors, M3 surface hierarchy, outlines). `SportM8sTheme.dark()` builds the M3 dark `ThemeData` (app bar, cards, dividers, text theme, buttons, input decoration, snackbars) + custom `datePickerTheme()`/`timePickerTheme()` + `setSystemUi()`. App is **dark-only**.
- **`color_palette.dart`** — additional palette definitions.
- **`lib/gen/assets.gen.dart`** — `flutter_gen`-generated typed asset accessors (regen via `build_runner`).

## 9. Localization (`l10n/`)

`l10n.yaml` + `generate: true`. `app_en.arb` (template) and `app_pl.arb`. Keys cover auth,
agreements, profile, map, events, all `SportEventType` names (full + short), sport dropdown
labels, calendar weekday names. Access via generated `AppLocalizations`. Legal text is
additionally loaded as raw HTML from `assets/text/` (locale-selected).

## Key architectural takeaways

- **Poll-based, not push:** 10s timer re-fetches + id-diffs; no realtime listeners for events.
- **Identity vs data are separate:** Firebase = identity/ID tokens; custom Cosmos-backed REST API = all event/user data.
- **Four state mechanisms** coexist (Riverpod / Bloc / bespoke FSM / `ChangeNotifier`) — the main inconsistency.
- **Marker collision** is a distinctive custom subsystem (measure global rects post-frame → pairwise tests → hide overlapping panels).
- `map/` is the largest, most coupled package; `features/auth/` is the cleanest split.
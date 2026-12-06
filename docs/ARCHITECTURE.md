# SportM8s — Architecture

A deep dive into how the app is put together. For a file-by-file listing see `CODE_MAP.md`;
for the network layer see `BACKEND_AND_SERVICES.md`. Paths are as of the 2026-12-06 folder
reorganization.

## 1. App entry & bootstrap

**`lib/main.dart`** — `main()` is async and, in order:
1. `WidgetsFlutterBinding.ensureInitialized()`
2. `LoggerConfig.initialize(isDevelopment: !dart.vm.product)` — logging up first
3. Hooks `FlutterError.onError` → routes framework errors to the logger
4. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`
5. Locks orientation to portrait
6. `runApp(ProviderScope(child: SportM8sApp()))` — the Riverpod root

**`lib/app/sportm8s_app.dart`** — `SportM8sApp` (`ConsumerStatefulWidget`):
- Starts a `DeepLinkHandler` (`app/deep_link_handler.dart`, `app_links`): path
  `/open-app?mode=resetPassword` → `/password-reset`, otherwise → `/email-verified`. Uses the
  global `navigatorKey`.
- Builds `MaterialApp` with `theme: SportM8sTheme.dark()`, `routes: appRoutes`
  (`app/app_routes.dart`), localization delegates (`en`, `pl`) and **`home: AuthGate()`**.

**Named routes:** `/login`, `/email-signin`, `/email-signup`, `/aggreements`,
`/change-profile-screen`, `/map-root-screen` (→ `HomeScreen`), `/email-verify`,
`/email-verified`, `/password-reset`.

### Start-up / session flow
```
AuthGate (features/auth/presentation/auth_gate.dart) — decides once, on app start
  no persisted Firebase user, or unverified email user → LoginScreen
  verified user → AuthConnectionApi.connectToServer(Login)
      fails → "could not connect" screen (Retry / Sign out)
      ok    → AggreementsScreen(resumingSession: true)
LoginScreen / EmailAuthScreen (fresh login) → connectToServer → /aggreements (or /email-verify)
AggreementsScreen → Privacy Policy → Terms of Service (each confirmed with the server)
      → /map-root-screen  if resuming AND ProfileStorage.hasConfirmedProfile
      → /change-profile-screen otherwise
ChangeDisplayProfileScreen → /map-root-screen (HomeScreen)
Sign out: signOutAndReturnToLogin (features/auth/presentation/sign_out_flow.dart),
  from the HomeDrawer or AuthGate → Firebase sign-out, clear ProfileStorage account flags,
  reset the navigation stack to /login.
```
AuthGate does not react to later auth changes; screens navigate on their own after sign-in.

## 2. State management (four coexisting mechanisms)

The most important thing to understand about the codebase — **four** approaches are used side
by side. When editing a feature, follow whatever it already uses.

### Riverpod — dependency injection, auth stream, current user
- `authServiceProvider`, `authStateProvider` (`StreamProvider<User?>`) — `features/auth/data/auth_service.dart`
- `authConnectionApiProvider` — `features/auth/data/auth_connection_api.dart`
- `apiClientProvider` — builds an `IOClient` (dev-only bad-cert callback) wrapping `ApiClient` (`core/network/api_client.dart`)
- `eventsApiProvider` (`features/events/data/events_api.dart`), `userApiProvider` (`features/user/data/user_api.dart`)
- `currentUserProvider` (`FutureProvider<CurrentUser>`, `features/user/application/current_user_provider.dart`) — the backend (Cosmos) user ID for the signed-in Firebase account; re-resolves when the Firebase uid changes; on failure `readCurrentUserOrShowError` shows the error and invalidates it so the next tap retries
- `aggreementStorageProvider` + `agreementUpdateProvider` (`features/aggreements/data/aggreement_storage.dart`), `profileStorageProvider` (`features/user/data/profile_storage.dart`)
- `sportEventController` (`features/map/engine/sport_event_controller.dart`)

Pattern for `StatefulWidget`s: keep `State`, use a `Consumer` builder in `build` and
`ProviderScope.containerOf(context)` outside it.

### Bloc — calendar filtering only (`features/calendar/bloc/`)
- `CalendarQueryContainerBloc` re-emits updated immutable state on each event
- Events: `CalendarSportEventChangedEvent`, `CalendarEventDistanceChangedEvent`, `CalendarEventDateRangeChanged`
- State: `queriedSportEventType`, `queriedEventDistanceType`, `barDateContainer` (`CalendarBarDateContainer`, `calendar/domain/`)
- Provided in `CalendarScreen` via `BlocProvider`; dispatched from `calendar_events_sorter.dart` and `calendar_week_bar.dart`

### Hand-rolled state machine — map navigation flows (see §3)

### `ChangeNotifier` controllers — informal fourth layer
`SportEventController`, `MapSideViewController`, `MapViewDataContainer`, `MapIconController`,
`MapModifyEventController`, `MapViewBottomPanelController` — manual
`addListener` / `notifyListeners` / `setState`.

## 3. The map state machine

Generic engine in **`core/state_machine/`**, map states in **`features/map/state_machine/`**.
A classic **State pattern / graph FSM**, implemented by hand.

- **`state_instance.dart`** — abstract `StateInstance` holds its allowed transitions
  (`_connections`), a resolver ref, and abstract `onEntered`/`onExited(context)`.
  `registerConnection()` adds an edge; `goToState(Type, context)` finds a connected state of
  that runtime type, runs `onExited` on current + `onEntered` on target.
  `StateInstanceWidgetType` (same folder) describes how many widgets a state pushes.
- **`state_machine_resolver.dart`** — `StateMachineResolver` tracks `currentState`, exposes
  `goToState(Type, context)`, `enterDefaultState()`, `isCurrentStateActive(Type)`.
- **`state_machine_map_resolver.dart`** — concrete resolver. `init()` instantiates the five map
  states, wires edges, and enters idle. Constructed with `SportEventEngine`,
  `MapCallbacksContainer`, `MapSideViewController`, `MapViewDataContainer`.
- Since Phase 1.1 the state machine stays in sync with the `Navigator` (system back no longer
  desyncs it).

**Transition graph:**
```
Idle ──► SelectPoint ──► CreateEventScreen
  │  ◄───────┘   ◄───────────┘        (reverse edges back to Idle / SelectPoint)
  ├──► JoinEvent ──► Idle
  └──► EditEvent ──► Idle
```

Map states:
- `state_instance_map_idle.dart` — resting state, map interactive
- `state_instance_map_create_event_select_point.dart` — sets `MapScreenType.MapSelectEventPosition`, pushes `MapSelectEventPosition`; next → create-event screen
- `state_instance_map_create_event_screen.dart` — pushes `MapCreateEventPanel`; on apply runs the create callback
- `state_instance_map_join_event.dart` — pushes `MapJoinEvent`; app-bar title by past/join type; refreshes the engine after user actions
- `state_instance_map_edit_event.dart` — pushes `MapEditEvent`; on delete → back to idle + engine update

Transitions are driven from `map_side_view.dart`, e.g.
`_stateMachineResolver.goToState(StateInstanceMapCreateEventSelectPoint, context)`.

## 4. Home shell & map feature

### Home (`features/home/presentation/`)
- **`home_screen.dart`** — `HomeScreen` (route `/map-root-screen`). Builds `MainSportEventRepository`
  + `SportEventEngine(SportEventController(), EventsApi(apiClient), repository, SportEventCalculator())`,
  starts loading `currentUserProvider` early, and swaps the body Map / Calendar / Profile via `MapBodyType`.
- **`home_drawer.dart`** — Map / Calendar / Profile buttons + **Sign out**.

### Map view (`features/map/presentation/`)
- **`map_side_view.dart`** — the heart. `MapSideView` (Stateful + `TickerProviderStateMixin`) hosts
  `FlutterMap` with a `VectorTileLayer` (custom style) + `MarkerLayer`. On init it builds the
  `OSMMarkerDataCallbacks`, subscribes to the engine, starts it, initializes map data,
  `MapAnimations`, `MapCallbacksContainer`, and the `StateMachineMapResolver`. Implements the
  create / join / edit apply callbacks (call `EventsApi` → blocking overlay via
  `EventServiceRequestType` → `showApiError` on failure → back to idle → `engine.update()`).
  On marker tap it resolves the current user (`readCurrentUserOrShowError`) and routes to Edit
  (`currentUser.isCreatorOf(event)`) or Join.
- **`map_side_view_controller.dart`** — `ChangeNotifier` holding `MapScreenType` + the shared `MapViewDataContainer`.
- **`map_view_initializer.dart`** — `MapViewDataContainer` (position / zoom / rotation / style) + `MapViewInitializer` (user location via geolocator; vector style from `https://maps.sportm8s.app/styles/sportm8s-dark/style.json`).
- `map_animations.dart` (camera animation), `markers/` (`MapIcon`, `MapIconController`, `MarkerInfoRow`), `panels/` (bottom panel + controller, center location pin).

### Engine (`features/map/engine/`)
- **`sport_event_engine.dart`** — orchestrates repository + controller + calculator + `EventsApi`.
  `initialize(OSMMarkerDataCallbacks)` starts `Timer.periodic(10s)` → `update()`. `update({force})`
  de-duplicates overlapping polls (one in flight, one queued), fetches events, id-diffs them into
  the repository, and fires `onSportEventChanged()` if anything changed. A failed fetch returns
  `null` and is **skipped** (it must not wipe the markers). `updateRects()` / `updateRectsNoAddition()`
  recompute panel collisions vs the visible bounds.
- **`sport_event_repository.dart`** — `MainSportEventRepository`: in-memory list of `MapSportEventData`;
  `updateSportEvents()` does an **id-based diff** (add new, delete missing, update matching in place);
  `getOSMMarkers()`, per-icon `MapMarkerRect`s, lookups by id, `rebuildMarkers()`.
- **`sport_event_controller.dart`** — `ChangeNotifier` change signal.
- **`sport_event_calculator.dart`** — pure geometry: pairwise overlap/containment tests of on-screen
  marker panels; sets each icon's `isColliding` so overlapping panels hide.

### Domain (`features/map/domain/`)
- **`map_sport_event_marker.dart`** — `MapSportEventData` pairs a `flutter_map` `Marker` with a `MapEventData`; `fromJson(json, OSMMarkerDataCallbacks)` parses server JSON and builds the marker widget via the callbacks.
- **`osm_marker_data_callbacks.dart`** — the callbacks the map view hands to the engine (marker widget builder, marker size, zoom).
- `map_marker_rect.dart` (icon id + `Rect` + `MapIcon`), `map_callbacks_container.dart`, `map_enums.dart`.

### Marker / event data flow (end to end)
```
10s poll timer (SportEventEngine)
  → EventsApi.fetchUpdate()   (paginated GET SportMap/getSportEvents, loops on continuation token;
                               null on failure → skip the diff)
  → MainSportEventRepository id-diff
  → MapSportEventData.fromJson builds markers
  → SportEventController.notifyListeners()
  → MapSideView.setState re-reads getOSMMarkers()
  → post-frame: each MapIcon measures its panel Rect
  → SportEventCalculator flags collisions → overlapping panels hide
Tap a marker → currentUser.isCreatorOf(event) → state machine → Edit or Join
```

## 5. Events feature (`features/events/`)

- **Domain:** `map_event_data.dart` — `MapEventData` (mutable core event: name, description,
  `SportEventType`, `LatLng position`, `Capacity`, `eventID`, `creatorID`,
  `Map<String, Participant> participantsIDs`, `eventStartDate`, `eventDuration`; `update()` does
  field-level change detection + subscriber callbacks), plus `Capacity`, `Participant`,
  `EventDateTimeContainer`. `event_enums.dart`, `event_utility.dart` (sort by day, participation,
  past / join / modify display type, param icons).
- **Data:** `events_api.dart` — see `BACKEND_AND_SERVICES.md`.
- **Presentation:**
  - `create/map_create_event.dart` — `MapCreateEventPanel`: form (name, description, max participants, sport type, date/time) backed by `MapModifyEventController`, validated by `MapModifyEventValidator`; builds a `MapEventData` with a placeholder position (real position injected in `MapSideView`).
  - `create/map_select_event_position.dart` — full-screen map to pick the coordinates.
  - `edit/map_edit_event.dart` — `MapEditEvent` (`ConsumerStatefulWidget`): same fields **plus a participants list** (`getMapEventParticipantsDisplayNames`, each row a `MapEventParticipantWidget` with remove), update + delete buttons; errors via `showApiError`.
  - `join/map_join_event.dart` + `map_event_join_scroll_view.dart` + `widgets/map_event_join_button.dart` — join / leave (uses `currentUser.isParticipantOf` / `isCreatorOf`).
  - `controllers/map_modify_event_controller.dart` — `ChangeNotifier` with all text controllers, focus nodes, values; `initWithMapEventData()` seeds it for editing.
  - `sport_utility.dart` — `SportEventUtils`: sport type → icon / name / colour.
  - Shared chrome: `widgets/map_event_panel_container.dart`; generic card: `shared/widgets/card_container.dart`.

## 6. Auth, agreements & user

### Auth (`features/auth/`)
- **`data/auth_service.dart`** — `AuthService` over FirebaseAuth + GoogleSignIn: `signInWithGoogle`,
  `signInWithEmailPassword`, `signUpWithEmailPassword` (verification email `ActionCodeSettings`
  url `https://auth.sportm8s.app/auth/verified`), `signOut`, `hasUserVerifiedEmail`,
  `sendPasswordResetEmail`, error-code → message mappers, `connectToBackendServer(…)` (wraps
  `AuthConnectionApi.connectToServer` with a SnackBar on failure). Exposes `AuthResult`.
- **`data/auth_connection_api.dart`** — `AuthConnectionApi`: `connectToServer(APIAuthConnectionType)`
  → `POST /api/auth/connect` (new user → `UserApi.updateUserData`, handles 307 / 500) and
  `testConnection()` → `GET /api/auth/health`.
- **Presentation:** `auth_gate.dart` (§1), `sign_out_flow.dart`, screens `login`, `email_auth`
  (`EmailAuthScreen(authConnectionType: Login|Signup)`, validates via `AuthFieldValidationHelper`,
  routes to `/aggreements` if verified else `/email-verify`), `email_verify`, `email_verified`,
  `reset_password`, `password_reset_success`.

### Agreements (`features/aggreements/`)
- `aggreements_screen.dart` gates sequentially on Privacy Policy → Terms of Service using
  `AggreementStorage` (a local `true` flag is only a hint; it is always confirmed with the server),
  loading localized HTML from `assets/text/` (PL/EN) rendered with `flutter_html`.
- `privacy_policy_screen.dart` renders one document + consent checkbox (`AggreementWidget`).

### User (`features/user/`)
- `UserApi` (profile, agreements, `getUserID`), `ProfileStorage` (profile reads/writes through
  `UserApi` + the local "profile confirmed on this device" flag), `currentUserProvider`,
  `ChangeDisplayProfileScreen`, `ProfilePictureWidget`.

## 7. Calendar feature (`features/calendar/`)

- **`presentation/calendar_screen.dart`** — `CalendarScreen(sportEventEngine)` wraps everything in
  `BlocProvider<CalendarQueryContainerBloc>`; lays out `CalendarTopBar`, `CalendarWeekBar`,
  `CalendarEventsSorter`, and `CalendarEventsBrowser`. Tapping a tile resolves the current user and
  opens `MapEditEvent` (creator) or `MapJoinEvent`.
- **Widgets:** `calendar_week_bar` (week tiles + date picker → `CalendarEventDateRangeChanged`),
  `calendar_events_sorter` (sport-type + distance dropdowns; `EventDistanceQueryType.fromLabel`),
  `calendar_events_browser` → `calendar_events_grid` → `calendar_events_tile`, `calendar_day_tile`,
  `calendar_overlapping_avatars`, `calendar_text_icon_container`, `calendar_top_bar`.
- **Domain:** `calendar_date_range` (`CalendarDateRange.fromSelectedDate` = Mon–Sun week),
  `calendar_bar_date_container`, `calendar_static_values`, `calendar_enums`.
- **Filtering:** `CalendarEventQuery.getEventDateTimeContainerQueried`
  (`domain/event_query_candidates.dart`) applies the sport-type, distance and date-range
  `MapEventDataQueryCandidate`s against the bloc state.

## 8. Theming & shared UI (`shared/`)

- **`theme/sportm8s_theme.dart`** — `SportM8sColors` brand palette (navy `primary #0F1C2E`, surface
  `#18283A`, sport-orange `accent #FF8C1A`, state colors, M3 surface hierarchy). `SportM8sTheme.dark()`
  builds the M3 dark `ThemeData` + `datePickerTheme()` / `timePickerTheme()` / `setSystemUi()`.
  App is **dark-only**. `theme/text_styles.dart` — event-widget `TextStyle` extensions.
- **`widgets/`** — `CardContainer` (rounded card used by auth, events and calendar), `InputDecorationFactory`.
- **`feedback/api_error_snackbar.dart`** — `showApiError(context, result, {failedAction})`.
- **`lib/gen/assets.gen.dart`** — `flutter_gen` typed asset accessors (regen via `build_runner`).

## 9. Localization (`l10n/`)

`l10n.yaml` + `generate: true`. `app_en.arb` (template) and `app_pl.arb`. Keys cover auth,
agreements, profile, map, events, API errors, all `SportEventType` names, calendar weekday names.
Access via generated `AppLocalizations`. Legal text is loaded as raw HTML from `assets/text/`
(locale-selected).

## Key architectural takeaways

- **Feature-first layout with enforced direction:** `core/` and `shared/` never import features.
- **Poll-based, not push:** 10s timer re-fetches + id-diffs; no realtime listeners for events.
- **Identity vs data are separate:** Firebase = identity / ID tokens; custom Cosmos-backed REST API = all event/user data.
- **Errors are values:** API calls return `ApiResult<T>`; UI shows them with `showApiError`.
- **Four state mechanisms** coexist (Riverpod / Bloc / bespoke FSM / `ChangeNotifier`) — the main inconsistency.
- **Marker collision** is a distinctive custom subsystem (measure global rects post-frame → pairwise tests → hide overlapping panels).

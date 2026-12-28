# SportM8s — Architecture

A deep dive into how the app is put together. For a file-by-file listing see `CODE_MAP.md`;
for the network layer see `BACKEND_AND_SERVICES.md`. Up to date with the UI/UX rework of
December 2026.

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
      ok    → AggreementsScreen
LoginScreen (Google) / EmailAuthScreen → connectToServer → /aggreements
      unverified email account → /email-verify → /aggreements once verified
AggreementsScreen → asks the server which required agreements are pending
      pending → shows them one by one (Privacy Policy, Terms of Service)
      none    → /map-root-screen        if this account confirmed its profile on this device
              → /change-profile-screen  otherwise
ChangeDisplayProfileScreen → /map-root-screen (HomeScreen)
Sign out: signOutAndReturnToLogin (features/auth/presentation/sign_out_flow.dart),
  from the account sheet, the agreements screens or AuthGate → optional confirmation,
  Firebase + Google sign-out, reset the navigation stack to /login.
```
AuthGate does not react to later auth changes; screens navigate on their own after sign-in.

## 2. State management (four coexisting mechanisms)

The most important thing to understand about the codebase — **four** approaches are used side
by side. When editing a feature, follow whatever it already uses.

### Riverpod — dependency injection, auth stream, loaded data
- **Services:** `authServiceProvider`, `authConnectionApiProvider`, `apiClientProvider` (builds an
  `IOClient` with a dev-only bad-cert callback), `eventsApiProvider`, `userApiProvider`,
  `aggreementStorageProvider`, `profileStorageProvider`
- **Auth stream:** `authStateProvider` (`StreamProvider<User?>`, `features/auth/data/auth_service.dart`)
- **Loaded data:**

| Provider | File | What it holds |
|----------|------|---------------|
| `currentUserProvider` | `user/application/current_user_provider.dart` | Backend (Cosmos) user ID; reloads when the Firebase uid changes. `readCurrentUserOrShowError` shows the error and invalidates it, so the next tap retries |
| `userProfileProvider` | `user/application/user_profile_provider.dart` | `UserProfile` (name, surname, display name, picture), loaded once per account; `save()` sends one request per given field |
| `userAvatarUrlProvider` | `user/application/user_avatar_provider.dart` | Avatar URL per user ID, kept for 10 minutes |
| `pendingAggreementsProvider` | `aggreements/application/pending_aggreements_provider.dart` | Agreements the account still has to accept; `accept()` |
| `currentPositionProvider` | `core/location/location_providers.dart` | The user's position, shared by the calendar's distances |
| `placeNameProvider` | `core/location/location_providers.dart` | Short place name per `LatLng`, kept for the session (reverse geocoding is rate-limited) |

Failed loads of the account-bound providers throw `CurrentUserLoadException`, which carries an
`ErrorResult`; screens show it with `apiErrorMessage` and a Retry button that invalidates the provider.

Pattern for `StatefulWidget`s: keep `State`, use a `Consumer` builder in `build` and
`ProviderScope.containerOf(context)` outside it.

### Bloc — calendar filtering only (`features/calendar/bloc/`)
- `CalendarQueryContainerBloc` re-emits immutable state on each event
- Events: `CalendarSportEventChangedEvent`, `CalendarEventDistanceChangedEvent`,
  `CalendarEventDayChangedEvent`, `CalendarFiltersClearedEvent`
- State: `queriedSportEventType` (`Invalid` = all sports), `queriedEventDistanceType`,
  `selectedDay` (`null` = all days), `hasActiveFilters`
- Provided in `CalendarScreen` via `BlocProvider`; dispatched from `calendar_events_sorter.dart`,
  `calendar_week_bar.dart` and the empty state in `calendar_events_browser.dart`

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
  `pushStateRoute(…, returnTo:)` pushes the state's screen and keeps the machine in sync with the
  `Navigator`: however the route is popped (AppBar, system back, code), the machine returns to
  `returnTo` if that state is still current.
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

Map states:
- `state_instance_map_idle.dart` — resting state, map interactive
- `state_instance_map_create_event_select_point.dart` — sets `MapScreenType.MapSelectEventPosition`, pushes `MapSelectEventPosition`; next → create-event screen
- `state_instance_map_create_event_screen.dart` — pushes `MapCreateEventPanel`; on apply runs the create callback
- `state_instance_map_join_event.dart` — pushes `MapJoinEvent`; app-bar title by past/join type; refreshes the engine after user actions
- `state_instance_map_edit_event.dart` — pushes `MapEditEvent`; on delete → back to idle + engine update

Transitions are driven from `map_side_view.dart`, e.g.
`_stateMachineResolver.goToState(StateInstanceMapCreateEventSelectPoint, context)`.
The event preview sheet (§4) is **not** a state: it is shown before the Join / Edit transition.

## 4. Home shell & map feature

### Home (`features/home/presentation/`)
- **`home_screen.dart`** — `HomeScreen` (route `/map-root-screen`): AppBar (brand title or tab name,
  account avatar) + Material 3 bottom `NavigationBar` with the Map / Calendar / Profile tabs
  (`MapBodyType`). Changing tabs slides in the direction of the tapped tab.
  - Builds `MainSportEventRepository` + `SportEventEngine(SportEventController(), EventsApi(apiClient), repository, SportEventCalculator())`
    and starts loading `currentUserProvider` early.
  - **Owns the engine and the `MapSideViewController`** and disposes both. The active tab's widget
    is rebuilt on every switch, but polling keeps running on the other tabs, and the map keeps its
    style, position and zoom.
- **`account_sheet.dart`** — `AccountAvatarButton` in the AppBar; opens a bottom sheet with the
  signed-in account, "edit profile" (switches to the Profile tab), "Credits & licenses" (route
  `/credits`, `features/credits/`) and **Sign out**. The map's copyright label
  (`map_attribution_label.dart`) opens the same credits screen.

### Map view (`features/map/presentation/`)
- **`map_side_view.dart`** — the heart. `MapSideView` (Stateful + `TickerProviderStateMixin`) hosts
  `FlutterMap` with a `VectorTileLayer` (custom style) + `MarkerLayer`. On init it builds the
  `OSMMarkerDataCallbacks`, subscribes to the engine, starts it, initializes map data,
  `MapAnimations`, `MapCallbacksContainer`, and the `StateMachineMapResolver`. While the map data
  loads it shows an animated illustration; a failure shows `EmptyState` with Retry. Implements the
  create / edit apply callbacks (call `EventsApi` under a `BlockingOverlay` whose message
  depends on `EventServiceRequestType` → `showApiError` on failure → `engine.update()`).
- **Marker tap:** resolve the current user (`readCurrentUserOrShowError`; no request when already
  loaded) → `showEventPreviewSheet` → if the user taps the action button, go to Edit
  (creator of an event that is not over) or Join (everyone else).
- **`map_side_view_controller.dart`** — `ChangeNotifier` holding `MapScreenType` + the shared `MapViewDataContainer`.
- **`map_view_initializer.dart`** — `MapViewDataContainer` (position / zoom / rotation / style) + `MapViewInitializer` (user location via geolocator; vector style from `https://maps.sportm8s.app/styles/sportm8s-dark/style.json`).
- **`markers/map_icon.dart`** — `MapIcon`: a pin made of a label pill (name, participants, "Today · 18:00"),
  a `SportBadge` and a pointer whose tip marks the exact position. The marker box is a fixed
  170×150 (`MapIcon.boxWidth/boxHeight`, repeated in `MapSportEventData`). The label fades out when
  it collides with another one; past events are drawn at 55% opacity. Only the label's opacity is
  animated: a transform would change the measured rect and disturb the collision check.
- `map_animations.dart` (camera animation), `panels/map_view_bottom_panel` (the "Create event" pill,
  + controller), `panels/map_location_pin_widget` (the "my location" button).

### User location
`LocationUtility.loadCurrentUserLocation` (`core/location/`) waits at most 8 s for a fix and falls
back to a recent last-known position. It is stateless; caching belongs to `currentPositionProvider`.

### Engine (`features/map/engine/`)
- **`sport_event_engine.dart`** — orchestrates repository + controller + calculator + `EventsApi`.
  `initialize(OSMMarkerDataCallbacks)` starts `Timer.periodic(10s)` → `update()`. `update()`
  de-duplicates overlapping polls (one in flight, one queued), fetches events, id-diffs them into
  the repository, and fires `onSportEventChanged()` if anything changed. A failed fetch returns
  `null` and is **skipped** (it must not wipe the markers). `updateRects()` / `updateRectsNoAddition()`
  recompute label collisions vs the visible bounds.
- **`sport_event_repository.dart`** — `MainSportEventRepository`: in-memory list of `MapSportEventData`;
  `updateSportEvents()` does an **id-based diff** (add new, delete missing, update matching in place);
  `getOSMMarkers()`, per-icon `MapMarkerRect`s, lookups by id, `rebuildMarkers()`.
- **`sport_event_controller.dart`** — `ChangeNotifier` change signal.
- **`sport_event_calculator.dart`** — pure geometry: pairwise overlap/containment tests of on-screen
  marker labels; sets each icon's `isColliding` so overlapping labels hide.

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
  → SportEventController.notifyListeners()   (map and calendar both listen)
  → MapSideView.setState re-reads getOSMMarkers()
  → post-frame: each MapIcon measures its label Rect
  → SportEventCalculator flags collisions → overlapping labels hide
Tap a marker → preview sheet → state machine → Edit or Join
```
In-place updates of one event reach its widgets through `MapEventData.registerToDataChange`
(used by `MapIcon` and `CalendarEventsTile`).

## 5. Events feature (`features/events/`)

- **Domain:** `map_event_data.dart` — `MapEventData` (mutable core event: name, description,
  `SportEventType`, `LatLng position`, `Capacity`, `eventID`, `creatorID`,
  `Map<String, Participant> participantsIDs`, `eventStartDate`, `eventDuration`; `update()` does
  field-level change detection + subscriber callbacks), plus `Capacity`, `Participant`.
  `event_enums.dart`, `event_utility.dart` (`eventStart`, `isEventPastDate`, past / join / modify
  display type, param icons). Note: `eventDuration` holds the **start time of day**, despite its name.
- **Data:** `events_api.dart` — see `BACKEND_AND_SERVICES.md`.
- **Presentation:**
  - `preview/event_preview_sheet.dart` — `showEventPreviewSheet`: bottom sheet with sport, name, when,
    description, capacity and one action. Resolves to `true` when the action is tapped.
  - `create/map_create_event.dart` — `MapCreateEventPanel`: section cards (details, sport, max
    participants, date/time) backed by `MapModifyEventController`, validated by
    `MapModifyEventValidator`; builds a `MapEventData` with a placeholder position (real position
    injected in `MapSideView`).
  - `create/map_select_event_position.dart` — full-screen map to pick the coordinates; the pin's tip
    marks the point and lifts while the map moves. `create/widgets/place_search_field.dart` on top
    finds a street / POI and flies to it. The picked place is `MapViewDataContainer.selectedPlace`; it is
    dropped once the pin is more than 1 km away.
  - `widgets/event_place_section.dart` — read-only "Place" card on the create and join screens:
    `eventPlaceName`, or a name looked up from the position (`placeNameProvider`) when it is empty.
  - `edit/map_edit_event.dart` — `MapEditEvent` (`ConsumerStatefulWidget`): the same cards **plus the
    participants list** with remove, and Save / Delete buttons. Removing and deleting ask for
    confirmation; errors via `showApiError`.
  - `join/map_join_event.dart` + `map_event_join_scroll_view.dart` + `widgets/map_event_join_button.dart`
    — hero header with a status chip, description, participants, join / leave button.
  - `controllers/map_modify_event_controller.dart` — `ChangeNotifier` with all text controllers, focus
    nodes, values; `initWithMapEventData()` seeds it for editing. The controller and the validator are
    **owned by the screen's `State`**, never by the widget.
  - `sport_utility.dart` — `SportEventUtils`: sport type → icon / name / colour.
  - `widgets/` — shared by the screens above and the calendar: `SportBadge`, `EventHeroHeader`,
    `EventParticipantsSection`, `SportTypePicker` (chips), `MaxParticipantsField` (−/+ stepper), …

## 6. Auth, agreements & user

### Auth (`features/auth/`)
- **`data/auth_service.dart`** — `AuthService` over FirebaseAuth + GoogleSignIn: `signInWithGoogle`,
  `signInWithEmailPassword`, `signUpWithEmailPassword`, `sendVerificationEmail` (`ActionCodeSettings`
  url `https://auth.sportm8s.app/auth/verified`), `sendPasswordResetEmail`, `hasUserVerifiedEmail`,
  `signOut`. No UI and no texts: sign-in returns an `AuthResult` and the email calls a `String?`,
  both with an **error code** (Firebase, Google or `AuthErrorCodes`).
- **`presentation/auth_error_message.dart`** — `authErrorMessage(l10n, code)` turns that code into a
  localized text; `showAuthMessage` shows it.
- **`data/auth_connection_api.dart`** — `AuthConnectionApi.connectToServer(APIAuthConnectionType)`
  → `POST /api/auth/connect` (new user → `UserApi.updateUserData`, handles 307 / 500).
- **Presentation:** `auth_gate.dart` (§1), `sign_out_flow.dart`, and the screens `login`, `email_auth`
  (`EmailAuthScreen(authConnectionType: Login|Signup)`), `email_verify` (checks for the verified
  email by itself, resend with cooldown), `email_verified`, `reset_password`, `password_reset_success`.
- **`presentation/widgets/`** — `auth_scaffold.dart` (`AuthScaffold` with a built-in busy overlay,
  `AuthLoadingScreen`, `AuthBrandMark`, `AuthStatusIcon`, `AuthPrimaryButton`, `AuthSwitchLine`),
  `auth_text_fields.dart` (`AuthEmailField`, `AuthPasswordField`), `auth_field_validation_helper.dart`.
  New auth-like screens should be built from these.

### Agreements (`features/aggreements/`)
- `pendingAggreementsProvider` asks the server about every type in `AggreementType.required`
  (Privacy Policy, Terms of Service). **The server decides.** The local per-account flag in
  `AggreementStorage` counts only when the server can't answer; without it the load fails and the
  screen offers Retry / Sign out.
- `aggreements_screen.dart` shows the pending documents one after another. A consent the server did
  not save shows an error and stays on the document.
- `aggreement_widget.dart` renders one document (HTML from `assets/text/` via `flutter_html`, in the
  app's language) with a reading progress bar; consent is possible only after scrolling to the end.
- There is no agreement versioning: existing users are not asked again when a text changes.

### User (`features/user/`)
- `UserApi` (profile, agreements, `getUserID`) and the providers from §2.
- `ProfileStorage` — only the local "this account confirmed its profile" flags, keyed by Firebase
  uid. They survive signing out, so each account is asked once per device.
- `ChangeDisplayProfileScreen` — with `embedded: true` it is the Profile tab (saves only the changed
  fields, stays on the tab); otherwise it is the one-time step after signing in (sends every field,
  then goes to Home).

## 7. Calendar feature (`features/calendar/`)

- **`presentation/calendar_screen.dart`** — `CalendarScreen(sportEventEngine)` wraps everything in
  `BlocProvider<CalendarQueryContainerBloc>`; lays out `CalendarWeekBar`, `CalendarEventsSorter` and
  `CalendarEventsBrowser`. It listens to the engine, so polled events appear while it is open;
  pulling down forces an update. Tapping an event opens `MapEditEvent` (creator, not over) or
  `MapJoinEvent` directly with the `Navigator`, without the map state machine.
- **Widgets:** `calendar_week_bar` (week with arrows + date picker; tapping a day filters, tapping it
  again shows all days; dots mark days with events) → `calendar_day_tile`; `calendar_events_sorter`
  (sport sheet, distance menu, clear button); `calendar_events_browser` (sections grouped by day,
  empty state) → `calendar_events_tile` → `calendar_overlapping_avatars`.
- **Domain:**
  - `calendar_sections.dart` — `CalendarSections.split(events, isMine:)`: *participating* (upcoming,
    joined or created), *upcoming* (everyone else's), *past* (own only). The split is per event,
    then grouped by day.
  - `event_query_candidates.dart` — `CalendarEventQuery.matches(event, query, position)`: sport, day
    and distance filters. A distance filter matches nothing until the position is known.
  - `calendar_enums.dart` — `EventDistanceQueryType` with `maxKm`.

## 8. Theming & shared UI (`shared/`)

- **`theme/sportm8s_theme.dart`** — `SportM8sColors` brand palette (navy `primary #0F1C2E`, surface
  `#18283A`, sport-orange `accent #FF8C1A`, state colors, M3 surface hierarchy). `SportM8sTheme.dark()`
  builds the M3 dark `ThemeData` incl. component themes (navigation bar, bottom sheet, dialog, chip, …).
  App is **dark-only**.
- **`theme/sportm8s_tokens.dart`** — `SportM8sRadius` and `SportM8sMotion`. Use these instead of
  literal radii, durations and curves. Everything is rounded; there are no sharp corners.
- **`animations/`** — `FadeSlideIn` (+ `.staggered` for lists), `PressableScale` (tappable cards and
  markers), `Pulse` (loading). Built with Flutter only, no animation package. `FadeSlideIn` and
  `Pulse` respect the platform's reduce-motion setting.
- **`widgets/`** — `CardContainer` (rounded card, optional title / icon / tap), `BlockingOverlay` (keep it
  in the tree and toggle `visible`), `EmptyState` (nothing here / error + action), `InfoChip`,
  `CapacityBar`, `BrandTitle` / `BrandWordmark`.
- **`feedback/`** — `showApiError(context, result, {failedAction})`, `apiErrorMessage(l10n, result)` for
  inline texts, `showConfirmDialog(…)` → `bool`.
- **`l10n/`** — `relativeDayLabel(context, date)` ("Today", "Tomorrow", …), `LocalisedKeyValue`.
- **`lib/gen/assets.gen.dart`** — `flutter_gen` typed asset accessors (regen via `build_runner`). SVGs from
  `assets/illustrations/` are drawn with `flutter_svg`: `Assets.illustrations.mapIllustration.svg(width: …)`.

## 9. Localization (`l10n/`)

`l10n.yaml` + `generate: true`. `app_en.arb` (template) and `app_pl.arb`. Keys cover navigation, auth,
agreements, profile, map, events, calendar, API errors and all `SportEventType` names.
Access via generated `AppLocalizations`. Legal text is loaded as raw HTML from `assets/text/`
(locale-selected).

## 10. Tests (`test/`)

Widget and unit tests per feature in `test/features/` (agreements, auth, calendar, profile). They
replace services with `Fake` classes through `ProviderScope(overrides: …)`, so no Firebase, network or
GPS is needed, and check the layouts on a small phone in both languages. The map, the engine and the
event forms have no tests yet. `test/widget_test.dart` is the default counter scaffold and fails.

## Key architectural takeaways

- **Feature-first layout with enforced direction:** `core/` and `shared/` never import features.
- **Poll-based, not push:** 10s timer re-fetches + id-diffs; no realtime listeners for events.
- **Identity vs data are separate:** Firebase = identity / ID tokens; custom Cosmos-backed REST API = all event/user data.
- **Errors are values:** API calls return `ApiResult<T>`; UI shows them with `showApiError`.
- **Relations are derived, not cached:** only the user's identity is cached; creator / participant is
  computed from the event each time.
- **Four state mechanisms** coexist (Riverpod / Bloc / bespoke FSM / `ChangeNotifier`) — the main inconsistency.
- **Marker collision** is a distinctive custom subsystem (measure global rects post-frame → pairwise tests → hide overlapping labels).

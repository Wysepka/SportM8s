# SportM8s — Project Guide (Claude Code)

> Project guide for Claude Code and for people working on the repo. It is tracked in git.
> Reference documentation lives in **`docs/`**. Local-only AI-assistant context (`.claude/`)
> and personal notes (`notes/`) are git-ignored.

SportM8s is a **Flutter mobile app** for discovering and joining local sport events on a
map. Users sign in (Firebase Auth: Google or email/password), see nearby sport events as
markers on a custom vector map, and create / join / edit / leave events. Event & user data
lives in a **custom REST backend backed by Azure Cosmos DB** (`api.sportm8s.app`) — Firebase
is used only for identity.

- **Package name:** `sportm8s` · **Version:** `1.0.0+1` · **Dart SDK:** `^3.6.0`
- **Region focus:** Poland (map bounds & default position are Poland/Warsaw)
- **Languages:** English + Polish (`l10n/`)
- **Theme:** dark-only Material 3 (navy `#0F1C2E` + sport-orange `#FF8C1A`)
- **Git remote:** `git@github.com:Wysepka/SportM8s.git` · main branch: `main`

## Documentation index

| File | What's in it |
|------|--------------|
| `CLAUDE.md` (this file) | Quick orientation, commands, conventions, gotchas |
| `docs/ARCHITECTURE.md` | Full architecture: state management, state machine, map engine, data flow |
| `docs/CODE_MAP.md` | Directory + file-by-file map of `lib/` and the repo, enum locations |
| `docs/BACKEND_AND_SERVICES.md` | The REST API surface, endpoints, result types, environment config |
| `notes/` (local, git-ignored) | Analysis + phased improvement plan + session notes (`analysis_29_11_26.md`, `folder_reorg_06_12_26.md`, …) |

When code changes make these docs wrong, update this file and the files in `docs/` (they are tracked).

## Build & run commands

The app reads build-time config via `--dart-define` (see `lib/core/config/app_environment.dart`):
- `APP_ENV` = `dev` \| `prod` (`dev` → LAN server + accepts bad TLS certs; `prod` → `https://api.sportm8s.app`)
- `WORKSTATION` = `pc` \| other (selects which hardcoded LAN IP is used in dev)

Flutter is pinned with **fvm** — prefix commands with `fvm`.

```bash
# Run in dev against local server (from a PC workstation)
fvm flutter run --dart-define=APP_ENV=dev --dart-define=WORKSTATION=pc

# Build release APK (production)          -> scripts/build_release_apk_vps.ps1
fvm flutter build apk --release --dart-define=APP_ENV=prod --dart-define=WORKSTATION=pc

# Build debug APK (dev)                   -> scripts/build_debug_apk_pc.ps1

# Regenerate assets / typed asset accessors (lib/gen/assets.gen.dart)
fvm flutter pub run build_runner build   # see IMPORTANT.txt

# Regenerate localization
fvm flutter gen-l10n

# Static analysis (expected result: "No issues found!")
fvm flutter analyze                        # uses analysis_options.yaml (flutter_lints)

# Tests (expected result: all pass)
fvm flutter test test/features
```

Tests cover agreements, auth, calendar and profile (`test/features/`); the map, the engine and the
event forms have none yet. `test/widget_test.dart` is the default counter scaffold and **always
fails**, so run `test/features`, not the whole folder.

## Tech stack at a glance

- **UI/Framework:** Flutter (Material 3, dark theme only)
- **Identity:** `firebase_core`, `firebase_auth`, `google_sign_in`
- **Map:** `flutter_map` + `vector_map_tiles` (custom style at `maps.sportm8s.app`), `latlong2`, `geolocator`, `geocoding`
- **Networking:** `http` (via `IOClient`), wrapped by `ApiClient` (`lib/core/network/api_client.dart`)
- **State:** `flutter_riverpod` (DI, auth stream, current user, profile, agreements, location) **and** `flutter_bloc` (calendar filters only) **and** a hand-rolled state machine + many `ChangeNotifier` controllers
- **Storage:** `shared_preferences` (agreement + profile flags, per account)
- **Other:** `flutter_svg` (illustrations), `flutter_html` (legal docs), `app_links` (deep links), `logger`, `uuid`, `intl`

## `lib/` layout (feature-first, reorganized 2026-12-06)

```
lib/
├── main.dart          bootstrap only (logger, Firebase, orientation, runApp)
├── app/               SportM8sApp (MaterialApp), app_routes, deep_link_handler
├── core/              no feature knowledge: config, network, logging, state_machine, location, time, extensions
├── shared/            reusable UI: theme + tokens, animations, widgets (CardContainer, EmptyState…), feedback (showApiError, showConfirmDialog), l10n helpers
├── dev/               test-data helpers only (random_utility) — never imported by app code
├── gen/               flutter_gen output (do not edit)
└── features/
    ├── auth/          sign-in/up, email verify, reset password, AuthGate, sign-out flow, AuthScaffold widgets
    ├── aggreements/   legal consent screen, pendingAggreementsProvider, AggreementStorage
    ├── user/          UserApi, ProfileStorage, current user / profile / avatar providers, profile screen
    ├── events/        MapEventData + EventsApi + preview sheet + create/edit/join event UI
    ├── map/           map view, marker engine (poll + collision), map state machine
    ├── calendar/      calendar screen, filter bloc, query filter, sections
    └── home/          HomeScreen (bottom NavigationBar: Map/Calendar/Profile) + account sheet
```

**Dependency rules** (verified clean after the reorg — keep it that way):
1. `core/` never imports `features/`, `shared/`, `app/` or `dev/`.
2. `shared/` may import `core/`, never `features/`.
3. `features/<x>/` may import `core/`, `shared/` and other features.
4. `app/` may import anything. Nothing imports `dev/`.

Inside a feature, layer folders exist only where there is content: `data/` (API, storage),
`domain/` (models, enums, pure logic), `application/` (providers), `presentation/` (screens,
widgets, controllers), plus `engine/`, `state_machine/`, `bloc/` where those apply.

## Conventions & things to know

- **Four state mechanisms coexist** (Riverpod, Bloc, a bespoke state machine, and `ChangeNotifier` controllers). Match whatever the surrounding feature already uses. See `docs/ARCHITECTURE.md §2`.
- **Riverpod in StatefulWidgets:** keep the `State` pattern; use a `Consumer` builder in `build`, `ProviderScope.containerOf(context)` outside it. Don't convert to `ConsumerState` just for that.
- **Enums live with their feature** (there is no central enum registry any more): `events/domain/event_enums.dart`, `map/domain/map_enums.dart`, `calendar/domain/calendar_enums.dart`, `aggreements/domain/aggreement_type.dart`, `user/domain/profile_display_property_type.dart`, `auth/data/auth_connection_type.dart`; core-level: `core/time/calendar_week_day.dart`, `core/state_machine/state_instance_widget_type.dart`. Enum value names are part of the wire format (sent via `.name`) → they stay UpperCamelCase (`// ignore_for_file: constant_identifier_names`).
- **API calls return `ApiResult<T>`** (sealed: `OkResult` / `OkResultPaginated` / `ErrorResult`) and never throw. Show failures with `showApiError(context, result)` (`shared/feedback/api_error_snackbar.dart`). `ApiClient.post/patch/getDynamicMap` are a legacy throwing API; only the unused `UserApi.resetAllAgreements` still calls one. Don't use them.
- **Auth calls return error codes**, not texts (`AuthResult.errorCode`); the UI localizes them with `authErrorMessage` (`auth/presentation/auth_error_message.dart`).
- **UI building blocks:** radii, durations and curves come from `SportM8sRadius` / `SportM8sMotion` (`shared/theme/sportm8s_tokens.dart`). Everything is rounded. Motion is subtle and uses only `shared/animations/` and Flutter's built-in widgets (no animation package). Check `shared/widgets/` (`BlockingOverlay`, `EmptyState`, `InfoChip`, …) before writing a new widget, and confirm destructive actions with `showConfirmDialog`.
- **Current user:** use `currentUserProvider` / `readCurrentUserOrShowError` (`features/user/application/current_user_provider.dart`), then `currentUser.isCreatorOf(event)` / `isParticipantOf(event)`. Don't call `UserApi.getUserID()` directly.
- **Logging:** use `LoggerService` (`lib/core/logging/logger_service.dart`, log lines are prefixed `[WYSPA WORKS]`). `LoggerConfig` is initialized in `main()`.
- **Data is poll-based, not push:** `SportEventEngine` polls the server every 10s and id-diffs the event list. No websockets / Firestore listeners.
- **Localization:** add keys to **both** `l10n/app_en.arb` and `l10n/app_pl.arb`; access via generated `AppLocalizations` (`AppLocalizations.of(context)`).
- **Spelling quirk:** "agreement" is misspelled **"aggreement"** throughout the codebase (`AggreementsScreen`, `AggreementType`, `features/aggreements/`, the `/aggreements` route). Keep it consistent. (Localization keys use the correct `agreement_…`.)
- **Imports:** use `package:sportm8s/...` imports.
- **Secrets are git-ignored:** `google-services.json`, `firebase.json`, keystores, `lib/config/secrets.dart`, `.env`.

## Known placeholders / dead code (don't be misled)

- `backend/` — only **1-byte placeholder files** (`Dockerfile`, `docker-compose.yml`, `SportM8s.API/Program.cs`, `.github/`). Signals an intended ASP.NET Core + Azure/Docker backend, but **no source is committed here** — the real backend is deployed externally.
- `src/` — empty directory. `path/to/` — stray empty folder.
- `lib/dev/random_utility.dart` — test-marker generator, kept for future use; not imported by app code.
- `flutter_secure_storage` dependency — in pubspec but not imported anywhere in `lib/`.
- Left over from the old calendar and forms, unused: `EventUtility.sortMapEventDatasByDay` / `getEventDateTimeContainerWithUserID`, `EventDateTimeContainer`, `EventDataTimeType`, the `getSportEventDropdownButtons…` helpers in `SportEventUtils`.
- Named route `'/map-root-screen'` opens `HomeScreen` (the route string kept its old name).

## Open work

See `TODO.txt` at the repo root for the running task list, and `notes/analysis_29_11_26.md`
(local) for the phased improvement plan (Phase 1 in progress; next is step 6 — tests). Larger
unfinished areas: event creator management (invites/notifications), notifications view,
event chats, navigation cleanup (`pushReplacementNamed` → `pushNamed`), and UI polish.

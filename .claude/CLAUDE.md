# SportM8s — Project Guide (Claude Code)

> This folder (`.claude/`) is **local-only** (git-ignored). It holds AI-assistant context
> and project documentation. Nothing here ships or is committed.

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
| `ARCHITECTURE.md` | Full architecture: state management, state machine, map engine, data flow |
| `CODE_MAP.md` | Directory + file-by-file map of `lib/` and the repo |
| `BACKEND_AND_SERVICES.md` | The REST API surface, endpoints, DTOs, Cosmos response shape |

## Build & run commands

The app reads build-time config via `--dart-define`:
- `APP_ENV` = `dev` \| `prod` (`dev` → LAN server + accepts bad TLS certs; `prod` → `https://api.sportm8s.app`)
- `WORKSTATION` = `pc` \| other (selects which hardcoded LAN IP is used in dev)

```bash
# Run in dev against local server (from a PC workstation)
flutter run --dart-define=APP_ENV=dev --dart-define=WORKSTATION=pc

# Build release APK (production)          -> scripts/build_release_apk_vps.ps1
flutter build apk --release --dart-define=APP_ENV=prod --dart-define=WORKSTATION=pc

# Build debug APK (dev)                   -> scripts/build_debug_apk_pc.ps1

# Regenerate assets / localization / typed asset accessors
flutter pub run build_runner build       # see IMPORTANT.txt

# Static analysis
flutter analyze                           # uses analysis_options.yaml (flutter_lints)
```

There is effectively **no test suite** — only the default `test/widget_test.dart` scaffold.

## Tech stack at a glance

- **UI/Framework:** Flutter (Material 3, dark theme only)
- **Identity:** `firebase_core`, `firebase_auth`, `google_sign_in`
- **Map:** `flutter_map` + `vector_map_tiles` (custom style at `maps.sportm8s.app`), `latlong2`, `geolocator`, `geocoding`
- **Networking:** `http` (via `IOClient`) — this is the real transport. `dio` is in pubspec but unused.
- **State:** `flutter_riverpod` (DI + auth stream) **and** `flutter_bloc` (calendar filters only) **and** hand-rolled state machine + many `ChangeNotifier` controllers
- **Storage:** `shared_preferences`, `flutter_secure_storage`
- **Other:** `flutter_html` (legal docs), `app_links` (deep links), `logger`, `uuid`

## Conventions & things to know

- **Feature-folder layout** under `lib/` (`map/`, `events/`, `calendar/`, `features/auth/`, `core/`, `services/`). `features/auth/` uses a cleaner `domain/`+`presentation/` split; the rest is flatter.
- **Four state mechanisms coexist** (Riverpod, Bloc, a bespoke state machine, and `ChangeNotifier` controllers). This is the biggest inconsistency — match whatever the surrounding feature already uses. See `ARCHITECTURE.md §2`.
- **Central enum registry:** `lib/core/enums/enums_container.dart` — most app enums live here (`SportEventType`, `MapBodyType`, `EventServiceRequestType`, etc.).
- **Logging:** use `LoggerService` (`lib/core/logger/logger_service.dart`, log lines are prefixed `[WYSPA WORKS]`). `LoggerConfig` is initialized in `main()`.
- **Data is poll-based, not push:** `SportEventEngine` polls the server every 10s and id-diffs the event list. No websockets/Firestore listeners for events (despite `cloud_firestore` being a dependency).
- **Localization:** add keys to **both** `l10n/app_en.arb` and `l10n/app_pl.arb`; access via generated `AppLocalizations` (`AppLocalizations.of(context)`).
- **Spelling quirk:** "agreement" is misspelled **"aggreement"** throughout the codebase (`AggreementsScreen`, `AggreementType`, routes). Keep it consistent when touching that code.
- **Secrets are git-ignored:** `google-services.json`, `firebase.json`, keystores, `lib/config/secrets.dart`, `.env`.

## Known placeholders / dead code (don't be misled)

- `backend/` — only **1-byte placeholder files** (`Program.cs`, `Dockerfile`, `docker-compose.yml`, `azure-deploy.yml`). Signals an intended ASP.NET Core + Azure/Docker backend, but **no source is committed here** — the real backend is deployed externally.
- `src/` — empty directory.
- `dataconnect/` + `dataconnect-generated/` — Firebase Data Connect boilerplate (the default movie-review template). **Unused.**
- `lib/core/network/http_client.dart`, `lib/dto/sport_event_dto.dart`, `lib/services/server_service.dart` line 1 — empty/stub.
- `lib/core/config/auth_config.dart` — **Azure AD B2C** constants, legacy/unused (auth is Firebase now).
- `dio` and `cloud_firestore` dependencies — present but not used in reviewed code paths.

## Open work

See `TODO.txt` at the repo root for the running task list. Larger unfinished areas:
event creator management (invites/notifications), notifications view, event chats,
navigation cleanup (`pushReplacementNamed` → `pushNamed`), and various UI polish items.
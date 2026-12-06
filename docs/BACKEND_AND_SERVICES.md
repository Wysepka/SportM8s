# SportM8s — Backend & Services

How the Flutter app talks to the outside world. For the widgets that consume this, see
`ARCHITECTURE.md`. Paths are as of the 2026-12-06 folder reorganization.

## The big picture

- **Identity** is Firebase (`firebase_auth` + `google_sign_in`). Firebase issues an **ID token**.
- **All app data** (events, users, profiles, agreements) comes from a **custom REST API** at
  `https://api.sportm8s.app`, backed by **Azure Cosmos DB**.
- Every API request attaches the Firebase ID token as `Authorization: Bearer <token>`.
- Cosmos shows through in continuation-token pagination (`continuationToken` in the envelope).

> The `backend/` folder in this repo is **placeholder-only** (1-byte `Dockerfile`,
> `docker-compose.yml`, `SportM8s.API/Program.cs`, plus `.github/`). It signals an intended
> ASP.NET Core API deployed to Azure via Docker + GitHub Actions; the real backend source
> lives in a separate repo.

## Related hosted services (SportM8s domains)

| URL | Purpose |
|-----|---------|
| `https://api.sportm8s.app` | Production REST API (events, users, auth-connect) |
| `https://maps.sportm8s.app/styles/sportm8s-dark/style.json` | Vector map tile style |
| `https://auth.sportm8s.app/auth/verified` | Email-verification landing (Firebase `ActionCodeSettings`) |

## Environment / base URL (`lib/core/config/app_environment.dart`)

`AppEnvironment` reads `--dart-define` values as compile-time constants:
- `APP_ENV` → `AppEnvironment.isRunningLocally = (APP_ENV == 'dev')`
- `WORKSTATION` → `AppEnvironment.isRunningOnPc = (WORKSTATION == 'pc')`

`AppEnvironment.baseUrl`:
- **prod:** `https://api.sportm8s.app`
- **dev:** hardcoded LAN IPs, e.g. `http://192.168.33.13:32783` (PC), `http://192.168.100.32:32783`
  (other), plus iOS simulator/device branches. In dev the `IOClient`'s `badCertificateCallback`
  returns `true` (accepts self-signed certs).

## Network core (`lib/core/network/`)

### `ApiClient` (`api_client.dart`)
- Wraps an `IOClient`; provided via `apiClientProvider` (Riverpod). Has no feature knowledge.
- **`request(HttpMethod method, String endpoint, {body, query})` → `Future<ApiResult<ApiPayload>>`**
  — sends an authenticated request to `/api/<endpoint>`, 10 s timeout, removes the envelope.
  **Never throws**: missing user, timeout, socket/TLS/client errors and bad JSON all come back as
  `ErrorResult` with an `ApiErrorCodes` value.
- Legacy throwing API, kept only for `UserApi` until it is migrated: `post`, `patch`,
  `getDynamicMap` (throw `HttpException` on failure).

### Result types
- **`api_result.dart`** — sealed `ApiResult<T>` (`success`, `statusCode`):
  `OkResult<T>{data, correlationID}`, `OkResultPaginated<T>{data, continuationToken, correlationID}`,
  `ErrorResult<T>{error: ApiError, correlationID}`; `mapData` extension to transform the data.
- **`api_envelope.dart`** — `ApiEnvelope.parse(httpStatus, body)` → `ApiResult<ApiPayload>`.
  Accepts every envelope shape the backend uses:
  - `{ "okResult": { "statusCode", "data", "continuationToken" } }` (most endpoints)
  - `{ "statusCode", "data" }` at the top level (e.g. `User/getUsersDisplayName`)
  - `{ "errorCode", "errorMessage" }` or ASP.NET ProblemDetails `{ "status", "title", "detail" }`
    — treated as errors even when the HTTP status is 2xx
  - an empty body (success, `null` data)

  `ApiPayload{data, continuationToken}` is the unwrapped success content.
- **`api_error.dart`** — `ApiError{errorCode, errorMessage, fieldErrors?}`; `ApiErrorCodes`
  client-side codes: `noAuthenticatedUser -1`, `timeout -2`, `network -3`, `invalidResponse -4`, `unknown -5`.
- **`list_response.dart`** — `ListResponse<T>.fromJson` generic list wrapper.

### Showing errors (`lib/shared/feedback/api_error_snackbar.dart`)
`showApiError(context, result, {failedAction})` — logs the error and shows a localized SnackBar
for an `ErrorResult` (no-op on success). Returns `true` when an error was shown:
`if (showApiError(context, result)) return;`.

## Feature APIs

### `AuthConnectionApi` (`features/auth/data/auth_connection_api.dart`, `authConnectionApiProvider`)
- `connectToServer(APIAuthConnectionType)` → `POST /api/auth/connect` with
  `{authConnectionType: "login" | "signin"}` (mapped by `AuthConnectionTypeMapper`). On
  `isNewUser` it calls `UserApi.updateUserData`. Handles 500 and a manual 307 redirect. Returns `bool`.
- `testConnection()` → `GET /api/auth/health` (diagnostic logging only).

### `EventsApi` (`features/events/data/events_api.dart`, `eventsApiProvider`)
All methods return `ApiResult` except `fetchUpdate`.
- `fetchUpdate()` → `List<MapSportEventData>?` — used by the engine's 10 s poll; **`null` on failure**
  so the caller skips the diff instead of wiping markers.
- `getSportEventsFromServer(pageSize, continuationToken)` — paginated `GET SportMap/getSportEvents`,
  loops on the continuation token; skips single malformed events.
- `addSportEvent`, `joinSportEvent`, `leaveSportEvent`, `deleteSportEvent`, `updateMapEventData`,
  `removeParticipantFromEvent` → `ApiResult<bool>`
- `getMapEventParticipantsDisplayNames` → `ApiResult<ListResponse<UserDisplayNameIDDTO>>`
- `getIsCurrentUserEventCreator(eventID)` — kept, but the app now compares `event.creatorID`
  with `currentUserProvider` locally instead.

### `UserApi` (`features/user/data/user_api.dart`, `userApiProvider`)
- `getUserID()` → `ApiResult<String>` — use `currentUserProvider` instead of calling it directly.
- `updateUserData(user, client, token)` — called by `AuthConnectionApi` for a new user.
- Agreements: `updateAgreement`, `resetAllAgreements`, `checkAgreementStatus` (legacy throwing calls).
- Profile: `getUserProfileURL`, `getOtherUserProfileURL`, `getChangeProfilePictureDisplayStatus`,
  `getChangeProfileNameStatus` / `Surname` / `DisplayName`, `setProfileDisplayParam`.

### Local storage wrappers (SharedPreferences)
- `AggreementStorage` (`features/aggreements/data/aggreement_storage.dart`) — agreement flags; a
  local `true` is confirmed with the server (`checkAgreementStatus`); accepting notifies the server.
- `ProfileStorage` (`features/user/data/profile_storage.dart`) — profile reads/writes through
  `UserApi` + the local `ProfileDisplayChanged` flag (`hasConfirmedProfile`, cleared on sign-out).

## Known endpoints (as used by the app; all under `/api/`)

| Method | Path | Used by |
|--------|------|---------|
| GET    | `auth/health` | `AuthConnectionApi.testConnection` |
| POST   | `auth/connect` | `AuthConnectionApi.connectToServer` (login/signup handshake) |
| POST   | `user/update` | `UserApi.updateUserData` (new user) |
| GET    | `SportMap/getSportEvents?pageSize&continuationToken` | event polling |
| POST   | `SportMap/addSportEvent` | create event |
| PATCH  | `SportMap/joinSportEvent`, `SportMap/leaveSportEvent` | join / leave |
| PATCH  | `SportMap/updateSportEvent` | edit event |
| PATCH  | `SportMap/removeParticipantFromEvent` | creator removes a participant |
| DELETE | `SportMap/deleteSportEvent/{eventID}` | delete event |
| GET    | `SportMap/{eventID}/isCurrentUserEventCreator` | (unused by UI now) |
| POST   | `User/getUsersDisplayName` | participant display names |
| GET    | `User/getUserID` | `currentUserProvider` |
| PATCH  | `User/agreements` · POST `User/agreementsReset` · GET `user/agreement/{name}` | agreements |
| GET    | `User/profileUrl`, `User/userAvatarUrl/{userID}`, `User/profileDisplayChanged`, `User/profileName`, `User/profileSurname`, `User/profileDisplayName` | profile reads |
| PATCH  | `User/setProfileDisplayParam/{type}` | profile writes |

## Networking notes

- `http` (via `IOClient`) is the only transport. `dio` and `cloud_firestore` were removed in Phase 0.
- Events are polled every 10 s; there are no push / realtime channels.

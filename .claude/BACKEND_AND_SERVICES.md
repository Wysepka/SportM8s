# SportM8s — Backend & Services

How the Flutter app talks to the outside world. For the widgets that consume this, see
`ARCHITECTURE.md`.

## The big picture

- **Identity** is Firebase (`firebase_auth` + `google_sign_in`). Firebase issues an **ID token**.
- **All app data** (events, users, profiles, agreements) comes from a **custom REST API** at
  `https://api.sportm8s.app`, which is backed by **Azure Cosmos DB**.
- Every API request attaches the Firebase ID token as `Authorization: Bearer <token>`.
- Evidence the backend is Cosmos-backed: continuation-token pagination via the
  `x-ms-continuation` response field, and the `cosmos_response`/`cosmos_result` models.

> The `backend/` folder in this repo is **placeholder-only** (1-byte `Program.cs`, `Dockerfile`,
> `docker-compose.yml`, `azure-deploy.yml`). It signals an intended ASP.NET Core API deployed
> to Azure via Docker + GitHub Actions, but the real backend source lives in a separate repo.

## Related hosted services (SportM8s domains)

| URL | Purpose |
|-----|---------|
| `https://api.sportm8s.app` | Production REST API (events, users, auth-connect) |
| `https://maps.sportm8s.app/styles/sportm8s-dark/style.json` | Vector map tile style |
| `https://auth.sportm8s.app/auth/verified` | Email-verification landing (Firebase `ActionCodeSettings`) |

## Environment / base-URL resolution (`lib/services/server_service.dart`)

Controlled by `--dart-define` values, read as compile-time constants:
- `APP_ENV` → `isRunningLocally = (APP_ENV == 'dev')`
- `WORKSTATION` → `isRunningOnPc = (WORKSTATION == 'pc')`

`baseUrl`:
- **prod:** `https://api.sportm8s.app`
- **dev:** hardcoded LAN IPs per platform/workstation, e.g. `http://192.168.33.13:32783` (PC),
  `http://192.168.100.32:32783` (other), plus iOS simulator/device branches. In dev the
  `IOClient`'s `badCertificateCallback` returns `true` (accepts self-signed certs).

`app_consts.dart` also carries `AppConsts.IS_RUNNING_ON_LOCAL_SERVER` / `IS_PRODUCTION` flags.

## Service classes (`lib/services/`)

### `ServerService` (base client)
- Wraps an `IOClient`; provided via `serverServiceProvider` (Riverpod).
- Auth: `connectToServer(APIAuthConnectionType)` → `POST /api/auth/connect` (handles new-user →
  `updateUserData`, 307 redirect, 500). `testConnection()` → `GET /api/auth/health`.
- Generic verbs: `post`, `patch`, `delete` (all attach bearer token, 10s timeout, 401 handling).
- Reads: `getDynamicMap`, `getDynamicSimple`, and **`getDynamicMapPaginated`** (reads
  `x-ms-continuation` for Cosmos paging).

### `ServerSportService` (event API surface)
Returns typed `ApiResult` values; logs errors.
- `fetchUpdate()` / `getSportEventsFromServer()` — paginated `GET SportMap/getSportEvents` (loops on continuation token)
- `addSportEvent`, `joinSportEvent`, `leaveSportEvent`, `deleteSportEvent`
- `updateMapEventData`, `removeParticipantFromEvent`
- `getMapEventParticipantsDisplayNames` — `POST User/getUsersDisplayName`
- `getIsCurrentUserEventCreator`

### `ServerUserService` (profile + agreements)
- `updateUserData`
- Agreements: `updateAgreement`, `resetAllAgreements`, `checkAgreementStatus`, `updateUserAgreements`
- Profile: `getUserProfileURL`, `getOtherUserProfileURL`, profile name/surname/display-name/id getters, `setProfileDisplayParam`

## DTOs & result models

`lib/dto/`:
- **`api_result.dart`** — sealed `ApiResult<T>`: `OkResult<T>`, `ErrorResult<T>` (wraps `ApiError`), `OkResultPaginated<T>` (adds `continuationToken`).
- **`api_error.dart`** — `ApiError { errorCode, message }`
- **`list_response.dart`** — `ListResponse<T>.fromJson` generic list wrapper
- **`user_display_name_id_dto.dart`** — `UserDisplayNameIDDTO`
- **`sport_event_dto.dart`** — empty stub

`lib/core/models/`:
- **`server_response.dart`** — `ServerResponse { isSuccess, error }`
- **`cosmos_response.dart`** — `CosmosResponse { result }`
- **`cosmos_result.dart`** — `CosmosResult { resource, statusCode, eTag, message, success }` (models the Azure Cosmos DB response shape)

## Known endpoints (as used by the app)

| Method | Path | Used by |
|--------|------|---------|
| GET  | `/api/auth/health` | `testConnection` |
| POST | `/api/auth/connect` | `connectToServer` (login/signup handshake) |
| GET  | `/api/SportMap/getSportEvents` (paginated) | event polling |
| POST/PATCH/DELETE | `/api/...` (add/join/leave/update/delete event) | `ServerSportService` |
| POST | `/api/User/getUsersDisplayName` | participant display names |

## Networking notes

- `http` (via `IOClient`) is the **actual** transport everywhere.
- `dio` is a dependency in `pubspec.yaml` but **not used** in reviewed code paths.
- `cloud_firestore` is a dependency but **not used** for events (data comes from the REST API).
- `lib/core/network/http_client.dart` is an empty stub.
# Flutter Engineering Guidelines

**Status:** `APPROVED` | Applied in `apps/mobile/`

## Purpose and Scope

Standards for building the SprintX Flutter & Dart mobile application.

## Approved Stack

- Flutter & Dart (tested locally on Flutter 3.44 / Dart 3.12)
- `flutter_riverpod` for state management & DI
- `go_router` for declarative routing
- `dio` for HTTP API access
- `flutter_secure_storage` for sensitive client state
- `freezed` / `json_serializable` where helpful in feature phases
- Future phases: Firebase Auth, FCM, MapLibre, Razorpay Flutter SDK

## Architecture Rules

- Organize code by feature: `lib/features/<feature>/{presentation,application,domain,data}/`.
- Keep shared foundations in `lib/core/{config,theme,router,network,storage}/`.
- **No business logic in widgets.** Widgets render state and dispatch events to Riverpod controllers/notifiers.
- Pass environment configuration via `--dart-define` (e.g., `API_BASE_URL`, `ENVIRONMENT`); never hardcode production URLs or secrets.
- Always implement loading, empty, error, offline, success, and permission-denied states per the screen inventory.

## Testing & Quality

- Run `flutter analyze` (zero warnings/errors policy).
- Write unit tests for controllers/repositories and widget tests for screens and shared design components.
- Prefer immutable models and explicit typed error handling over uncaught exceptions.

## Open Questions

- Whether to adopt `build_runner` + `freezed` globally starting Phase 2 or selectively per feature DTO.
- Minimum supported iOS/Android OS versions for Firebase, MapLibre, and Razorpay SDK compatibility.

## Related Documents

- [Frontend Architecture](../architecture/FRONTEND_ARCHITECTURE.md)
- [Screen Inventory](../product/SCREEN_INVENTORY.md)
- [Testing Strategy](../implementation/TESTING_STRATEGY.md)

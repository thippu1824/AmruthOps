# AmruthOps Project Status

**Reviewed:** 2026-12-03  
**Branch:** `Refactor_Login`  
**HEAD:** `f018bba` â€” `Harden authentication and session management`

## Current baseline

AmruthOps is an Android-first Flutter/Dart client for the Spring Boot API. The selected stack is Riverpod 3, Dio, GoRouter, `flutter_secure_storage`, and `material_ui`. Authentication remains the stable baseline. Phase 1 added the reusable design system and authenticated app shell; business modules and live dashboard data are not implemented.

The Phase 1 work preserved the pre-existing authentication edits and documentation. It did not modify authentication implementation or login UI.

## Implemented structure

- `lib/main.dart`: Riverpod `ProviderScope` and `MaterialApp.router` startup.
- `lib/core/config/`: API base URL and timeouts.
- `lib/core/network/`: shared Dio client and auth interceptor.
- `lib/core/router/`: existing login, splash, role destination and unsupported-role routes. Four role routes now share the authenticated shell; route paths and redirect behavior remain unchanged.
- `lib/core/storage/`: secure session storage, legacy-key migration, serialized operations, invalidation and generation guards.
- `lib/core/theme/`: shared light theme and centralized color, typography, spacing, radius and elevation tokens.
- `lib/features/auth/`: login screen, auth API/repository/provider, and login response model.
- `lib/features/dashboard/presentation/`: reusable authenticated shell, role workspace metadata and temporary role landing content.
- `lib/shared/widgets/`: reusable header, content/metric cards, section header, buttons, status badge, and loading/empty/error states.
- `assets/images/amruth_logo.png`: configured brand image.
- `test/`: auth-flow, app-shell and startup-route widget tests.

The routes remain `/login`, `/splash`, `/super-admin`, `/dispatcher`, `/plant-coordinator`, `/supervisor`, and `/unsupported-role`. All four authenticated routes render the shared shell and role-specific landing copy. At present, each role exposes only its working Home destination; future modules are intentionally absent from navigation. No production KPIs or business-management screens exist yet.

## Authentication baseline

Login and refresh use `POST /api/auth/login` and `POST /api/auth/refresh`. The app restores sessions, persists rotated tokens, coordinates concurrent 401 refreshes, retries protected requests once, handles session expiry, and clears local credentials on logout. Secure storage supports the former individual keys and serializes reads/writes/deletes. Reads recheck invalidation after awaited secure-storage reads so an active read cannot return legacy credentials once logout starts.

Authentication is frozen as the stable baseline. Phase 1 changed no auth implementation and did not modify the login screen. Preserve the current implementation, login UI and `material_ui` imports in later phases unless the user explicitly approves a change.

## Verification

- `flutter analyze`: passed with no issues after Phase 1.
- `flutter test`: all 23 tests passed after Phase 1 (15 existing tests and 8 new shell tests).
- New shell tests cover all four roles, tablet navigation, role-route protection, unauthenticated protection and logout routing.
- Latest auth regression includes an active secure-storage read overlapping logout.
- No new packages were added for Phase 1.

## Known gaps and constraints

- No production dashboard KPIs, admin, workforce, planning, reporting, review or analytics UI is implemented.
- `README.md` is still the Flutter starter README.
- `lib/core/config/api_config.dart` points at a local HTTP address; deployment configuration is not established here.
- Backend source is not present in this repository. The supplied roadmap is the source for the broader API inventory; unspecified DTO details remain unknown.
- The latest auth hardening still needs on-device Samsung regression testing.

## Phase status and next task

**Phase 0 — Repository baseline and durable project memory: complete.**

**Phase 1 — Design system and authenticated app shell: complete.** Design tokens, shared widgets, responsive role shell and temporary role landing content are implemented and validated. No API integration was added.

**Next phase: Phase 2 — Super Admin dashboard.** Begin only after explicit user approval. Do not start it automatically.

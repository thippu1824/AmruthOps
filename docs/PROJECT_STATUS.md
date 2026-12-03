# AmruthOps Project Status

**Reviewed:** 2026-12-03  
**Branch:** `Refactor_Login`  
**HEAD:** `a48cd69` — `Landing page implementation` (working tree includes Phase 2 changes)

## Current baseline

AmruthOps is an Android-first Flutter/Dart client for the Spring Boot API. The selected stack is Riverpod 3, Dio, GoRouter, `flutter_secure_storage`, and `material_ui`. Authentication remains the stable baseline. Phase 1 added the reusable design system and authenticated app shell; Plant Management is implemented. User and role management, product management, and live dashboard data are not implemented.

The Phase 1 work preserved the pre-existing authentication edits and documentation. It did not modify authentication implementation or login UI.

## Implemented structure

- `lib/main.dart`: Riverpod `ProviderScope` and `MaterialApp.router` startup.
- `lib/core/config/`: API base URL and timeouts.
- `lib/core/network/`: shared Dio client and auth interceptor.
- `lib/core/router/`: existing login, splash, role destination and unsupported-role routes. Four role routes now share the authenticated shell; route paths and redirect behavior remain unchanged.
- `lib/core/storage/`: secure session storage, legacy-key migration, serialized operations, invalidation and generation guards.
- `lib/core/theme/`: shared light theme and centralized color, typography, spacing, radius and elevation tokens.
- `lib/features/auth/`: login screen, auth API/repository/provider, and login response model.
- `lib/features/dashboard/presentation/`: reusable authenticated shell, role workspace metadata and temporary role landing content. Plants is exposed only for the primary `SUPER_ADMIN` role.
- `lib/shared/widgets/`: reusable header, content/metric cards, section header, buttons, status badge, and loading/empty/error states.
- `lib/features/plants/`: plant DTO/page models, Dio API client, repository, Riverpod providers, directory, details and create/edit screens.
- `assets/images/amruth_logo.png`: configured brand image.
- `test/`: auth-flow, app-shell, startup-route and plant API/repository/UI/route tests.

The existing login, splash, role-home, and unsupported-role routes remain. Super Admin plant routes are `/super-admin/plants`, `/super-admin/plants/new`, `/super-admin/plants/:id`, and `/super-admin/plants/:id/edit`; they are restricted to the current primary-role authorization model. Other role navigation remains unchanged. The plant directory supports server search, active filtering and pages of 20, with create/edit/details and status confirmation.

## Authentication baseline

Login and refresh use `POST /api/auth/login` and `POST /api/auth/refresh`. The app restores sessions, persists rotated tokens, coordinates concurrent 401 refreshes, retries protected requests once, handles session expiry, and clears local credentials on logout. Secure storage supports the former individual keys and serializes reads/writes/deletes. Reads recheck invalidation after awaited secure-storage reads so an active read cannot return legacy credentials once logout starts.

Authentication is frozen as the stable baseline. Phase 1 changed no auth implementation and did not modify the login screen. Preserve the current implementation, login UI and `material_ui` imports in later phases unless the user explicitly approves a change.

## Verification

- `flutter analyze`: passed after Phase 2 with no issues.
- `flutter test`: all 44 tests passed after Phase 2 (15 authentication, 8 shell, and 21 plant/API/repository/route tests).
- Shell regression tests cover all four roles, tablet navigation, role-route protection, unauthenticated protection and logout routing. Plant tests cover supported API query/payloads, repository error mapping, loading/empty/error states, search/filter/pagination, create/edit/status confirmation, and role route protection.
- Latest auth regression includes an active secure-storage read overlapping logout.
- No new packages were added in Phase 1 or Phase 2.

## Known gaps and constraints

- No user/role management, product management, dashboard KPIs, workforce, planning, reporting, review or analytics UI is implemented. Backend source remains unchanged.
- `README.md` is still the Flutter starter README.
- `lib/core/config/api_config.dart` points at a local HTTP address; deployment configuration is not established here.
- Backend source is not present in this repository. The supplied roadmap is the source for the broader API inventory; unspecified DTO details remain unknown.
- The latest auth hardening still needs on-device Samsung regression testing.

## Phase status and next task

**Phase 0 — Repository baseline and durable project memory: complete.**

**Phase 1 — Design system and authenticated app shell: complete.** Design tokens, shared widgets, responsive role shell and temporary role landing content are implemented and validated.

**Phase 2 — Plant Management: complete.** Backend-backed directory, search/status filters, pagination, details, create/edit, status changes, SUPER_ADMIN-only routes/navigation, and regression tests are implemented. `flutter analyze` and `flutter test` pass.

**Next phase: Phase 3 — User and Role Management.** Requires explicit approval. Multi-role authorization surviving app restart is a Phase 3 requirement; Phase 2 retains primary-role authorization.

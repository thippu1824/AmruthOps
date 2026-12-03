# AmruthOps Project Status

**Reviewed:** 2026-12-04<br>
**Branch:** `Refactor_Login`  
**HEAD:** `5601a03` — `Plant CRUD implementation` (Phase 3 changes are uncommitted)

## Current baseline

AmruthOps is an Android-first Flutter/Dart client for the Spring Boot API. The selected stack is Riverpod 3, Dio, GoRouter, `flutter_secure_storage`, and `material_ui`. Phase 1 added the reusable design system and authenticated app shell; Phase 2 implemented Plant Management; Phase 3 implementation adds User and Role Management. Product management and live dashboard data are not implemented.

The Phase 1 work preserved the pre-existing authentication edits and documentation. It did not modify authentication implementation or login UI.

## Implemented structure

- `lib/main.dart`: Riverpod `ProviderScope` and `MaterialApp.router` startup.
- `lib/core/config/`: API base URL and timeouts.
- `lib/core/network/`: shared Dio client and auth interceptor.
- `lib/core/router/`: existing login, splash, role destination and unsupported-role routes. Four role routes now share the authenticated shell; route paths and redirect behavior remain unchanged.
- `lib/core/storage/`: secure session storage, legacy-key migration, serialized operations, invalidation and generation guards.
- `lib/core/theme/`: shared light theme and centralized color, typography, spacing, radius and elevation tokens.
- `lib/features/auth/`: login screen, auth API/repository/provider, and login response model.
- `lib/features/dashboard/presentation/`: reusable authenticated shell, role workspace metadata and temporary role landing content. The shell exposes Home for supported roles, Plants and Users when the assigned role set includes `SUPER_ADMIN`.
- `lib/shared/widgets/`: reusable header, content/metric cards, section header, buttons, status badge, and loading/empty/error states.
- `lib/features/plants/`: plant DTO/page models, Dio API client, repository, Riverpod providers, directory, details and create/edit screens.
- `lib/features/users/`: user DTO/page models, Dio API client, repository, Riverpod providers, searchable/filterable directory, details, create/edit, role management, status changes and admin password reset.
- `assets/images/amruth_logo.png`: configured brand image.
- `test/`: auth-flow, app-shell, startup-route and plant API/repository/UI/route tests.

The existing login, splash, role-home, and unsupported-role routes remain. Plant routes are `/super-admin/plants`, `/super-admin/plants/new`, `/super-admin/plants/:id`, and `/super-admin/plants/:id/edit`; User routes are `/super-admin/users`, `/super-admin/users/new`, `/super-admin/users/:id`, and `/super-admin/users/:id/edit`. Both admin features require `SUPER_ADMIN` in the authenticated role set. The directories use server-side search/filtering and pagination. User administration includes create, details, display-name edit, role updates, status confirmation and admin password reset.

## Authentication baseline

Login and refresh use `POST /api/auth/login` and `POST /api/auth/refresh`. The app restores sessions, persists rotated tokens, coordinates concurrent 401 refreshes, retries protected requests once, handles session expiry, and clears local credentials on logout. Secure storage supports the former individual keys and serializes reads/writes/deletes. Reads recheck invalidation after awaited secure-storage reads so an active read cannot return legacy credentials once logout starts.

Authentication preserves the existing login, refresh, secure-storage migration, generation and invalidation protections. Login and refresh now retain all assigned roles in the secure session record; restoration recovers the role set, and a `SUPER_ADMIN` membership takes precedence for the initial landing destination. The current primary role remains available for compatibility. The login UI and `material_ui` imports are unchanged.

## Verification

- `flutter analyze`: passed after Phase 2 with no issues.
- `flutter test`: all 44 tests passed after Phase 2 (15 authentication, 8 shell, and 21 plant/API/repository/route tests).
- Phase 3: `flutter analyze` passed with no issues. Tests were not run and no test cases were added, as directed; existing test doubles were updated for the expanded session record type.
- Shell regression tests cover all four roles, tablet navigation, role-route protection, unauthenticated protection and logout routing. Plant tests cover supported API query/payloads, repository error mapping, loading/empty/error states, search/filter/pagination, create/edit/status confirmation, and role route protection.
- Latest auth regression includes an active secure-storage read overlapping logout.
- No new packages were added in Phase 1 or Phase 2.

## Known gaps and constraints

- Product management, dashboard KPIs, workforce, planning, reporting, review and analytics UI are not implemented. Backend source remains unchanged. General user-to-plant access assignment is not part of Phase 3.
- `README.md` is still the Flutter starter README.
- `lib/core/config/api_config.dart` points at a local HTTP address; deployment configuration is not established here.
- Backend source is not present in this repository. The supplied roadmap is the source for the broader API inventory; unspecified DTO details remain unknown.
- The latest auth hardening still needs on-device Samsung regression testing.

## Phase status and next task

**Phase 0 — Repository baseline and durable project memory: complete.**

**Phase 1 — Design system and authenticated app shell: complete.** Design tokens, shared widgets, responsive role shell and temporary role landing content are implemented and validated.

**Phase 2 — Plant Management: complete.** Backend-backed directory, search/status filters, pagination, details, create/edit, status changes, SUPER_ADMIN-only routes/navigation, and regression tests are implemented. `flutter analyze` and `flutter test` pass.

**Phase 3 — User and Role Management: implementation delivered; verification pending.** User administration and multi-role session support are implemented. `flutter analyze` passes. Automated tests were not run and no test cases were added, per instruction; the project phase gate therefore remains pending test verification.

**Next phase:** Product Management (Phase 4) requires explicit approval after Phase 3 review and completion criteria are satisfied.

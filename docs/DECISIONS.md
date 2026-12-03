# AmruthOps Decisions

Decisions are recorded with their date and rationale. Update this log when a new architectural or business decision is approved; do not use it to silently turn assumptions into requirements.

## 2026-12-04 — Multi-role identity and Phase 3 scope

- Preserve every role returned by login and refresh in application state and the secure session record. For legacy stored sessions with only one role, continue restoring that role as a singleton set.
- Authorization and navigation use role membership rather than relying only on the first role. If `SUPER_ADMIN` is among a user's roles, Super Admin access and landing priority apply, including after application restart. Keep the existing `role` value as a compatibility/preferred-role field.
- Phase 3 does not assign users to plants and adds no user-to-plant table, API, or new plant-scope enforcement. The approved many-to-many general plant-access model remains a future backend concern; date-wise Supervisor workforce assignment remains separate.
- User administration uses the verified backend DTOs and routes. No backend code or dependencies are added.
- Phase 3 implementation is not marked complete until required automated test verification is performed; tests were not run in this task at the user's direction.

## 2026-12-03 — Project architecture

- Use Flutter/Dart with Riverpod 3 for state, Dio for HTTP, GoRouter for navigation, and `flutter_secure_storage` for local session data. This is the selected project architecture and is already used by authentication.
- Keep a feature-based layout under `lib/features/` and shared infrastructure under `lib/core/` and `lib/shared/` so features remain separable.
- Preserve `package:material_ui/material_ui.dart` imports. Replacing them with Flutter Material imports requires an explicit compatibility reason and user approval.

## 2026-12-03 — Authentication is a protected baseline

- Treat the current authentication flow as stable and preserve it during Phase 0 and unrelated phases. It includes rotation, coordinated 401 refresh, retry limits, secure storage migration, invalidation/generation race guards, and logout.
- Current verification is `flutter analyze` clean and 15 passing `flutter test` cases. Do not change this baseline unless the user explicitly authorizes auth work; keep its regression tests.
- There is no documented backend logout endpoint, so logout clears local credentials only.

## 2026-12-03 — API and product truth

- The supplied implementation roadmap is the current source for the broader backend inventory. The backend source is not in this Flutter repository; do not claim independent verification or invent DTO fields, endpoints, roles, statuses, or business rules.
- The backend is authoritative for business data and authorization. Do not display fabricated live metrics or make unsupported actions appear functional.
- Report remarks remain plain free text. Structured cleaning/loading fields, attendance, incentives, appraisal, and other undocumented capabilities require an approved backend/API decision before implementation.

## 2026-12-03 — Phase gates

- Complete one approved phase at a time. A phase is not complete until implementation is complete, `flutter analyze` passes, relevant automated tests pass, `PROJECT_STATUS.md` and `IMPLEMENTATION_ROADMAP.md` are current, new decisions are recorded, and `API_CONTRACT.md` is updated when verified API integration details change.
- Do not start the next phase without explicit user approval.

## 2026-12-03 — Phase 1 authenticated shell

- Keep the existing role route paths and authentication redirects; compose the shared authenticated shell at each existing role destination rather than restructuring routing.
- Until business modules are implemented, show only each role's functional Home destination. Do not add clickable links for future modules or show fabricated KPIs.
- Use a navigation drawer on phone-width layouts and a navigation rail on larger layouts, with shared responsive content constraints.
- Phase 1 introduces no API integration or new dependencies. Logout continues through the existing `AuthController.logout()` flow.

## 2026-12-03 — Plant management and authorization boundaries

- Phase 2 uses the existing primary-role authorization model. A Super Admin test account must have `SUPER_ADMIN` as its primary role. Multi-role authorization, including preservation across session restoration/restart, is an explicit Phase 3 requirement and is not a permanent limitation.
- General user-to-plant authorization is a many-to-many relationship: users may access multiple plants and plants may be accessible to multiple users. Backend authorization enforces access; Super Admin retains global access.
- General plant access is separate from date-wise Supervisor operational assignment through `workforce_assignments`. Do not merge the authorization and work-allocation relationships.
- Future operational forms for Supervisor, Dispatcher, and Plant Coordinator use centrally managed, versioned backend JSON/JSONB configurations. Reports retain their original form version for historical interpretation; bundled templates may seed configurations but are not the runtime source.
- Phase 2 plant UI uses the verified existing API only; it adds no dependencies and changes no backend/authentication code.

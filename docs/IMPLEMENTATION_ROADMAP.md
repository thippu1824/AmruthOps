# AmruthOps Flutter Implementation Roadmap

**Purpose:** This document is the persistent source of truth for implementing the AmruthOps Flutter application phase by phase without breaking completed work.

**Last reviewed:** 2026-12-04<br>
**Frontend:** Flutter / Dart, Android first  
**Backend:** Java 21, Spring Boot 3.5, PostgreSQL, Flyway, JWT, Cloudflare R2  
**Flutter architecture already selected:** Riverpod 3, Dio, GoRouter, flutter_secure_storage, feature-based structure  
**Package:** `com.amruthgroups.amruth_ops`  
**Flutter project:** `C:\AOF Plant Management App\UI Services\amruth_ops`

---

## 1. Product and visual direction

Use the supplied AmruthOrg mobile UI reference as the visual direction, not as a requirement to copy every pixel.

### Visual principles
- Agricultural, premium, clean and trustworthy.
- Deep forest green / dark green app bars and primary actions.
- White or very light warm-green surfaces.
- Subtle green-tinted page backgrounds.
- Rounded cards, restrained shadows, clear spacing and readable typography.
- Green for positive/completed states; amber for draft/pending; red for rejected/error states.
- Consistent iconography and clear empty/loading/error states.
- Responsive layouts for different Android screen sizes.
- Use the existing Amruth brand logo and assets already in the Flutter project.
- Keep the existing login screen design unless the user explicitly asks to change it.
- Avoid visual clutter, excessive gradients, tiny text and decorative elements that reduce usability.

### Reference screens
The supplied reference shows:
1. Login
2. Super Admin dashboard
3. Supervisor dashboard
4. Production plans
5. Create production report
6. Reports review and approval
7. Report details and history
8. Production analytics

These are visual references. Exact values shown in the image are illustrative and must never be hardcoded as live business data.

---

## 2. Existing Flutter implementation — known baseline

AmruthOps includes completed Phase 0 documentation, the Phase 1 design system/authenticated shell, Phase 2 Plant Management, and Phase 3 User and Role Management implementation. Phase 3 validation is pending automated tests, which were not run by instruction. The Flutter implementation uses Riverpod 3, Dio, GoRouter, `flutter_secure_storage`, a feature-based structure, and `package:material_ui/material_ui.dart` imports.

Authentication preserves login/refresh, secure session restoration, token rotation, coordinated one-time 401 retry, session-expiry handling, logout, legacy secure-storage migration, and logout/restoration race protection. Login, refresh and restoration now preserve the complete assigned role set; `SUPER_ADMIN` membership grants Super Admin route access and landing priority even when it is not the first role. The login UI and backend remain unchanged.

### Current Flutter structure
```text
lib/
  main.dart
  core/                  # config, network, router, storage, theme
  features/
    auth/                # login and session management
    dashboard/           # authenticated shell and role landing
    plants/              # models, API/repository, providers, screens
    users/               # models, API/repository, providers, administration screens
  shared/widgets/        # reusable design-system components
test/
  auth_flow_test.dart
  app_shell_test.dart
  widget_test.dart
  plant_route_test.dart
  features/plants/       # API, repository and widget tests
```

Plant and user management use the existing Dio client and Riverpod providers. Their routes require `SUPER_ADMIN` membership. Phase 3 provides server-side user search, role/status filters and pagination; create, details, display-name edit, multi-role assignment, status management and admin password reset. No product, dashboard KPI, workforce, production planning/reporting, review, or analytics UI has been implemented. Verification is recorded in `docs/PROJECT_STATUS.md`.
### Critical rules
- Do not rewrite working authentication.
- Do not change the login UI while implementing unrelated features.
- Do not remove or replace `material_ui` imports without an explicit compatibility reason and user approval.
- Before every phase, inspect the current code and Git diff.
- Implement one phase at a time.
- Run `dart format` on changed Dart files, `flutter analyze`, and relevant `flutter test`.
- Add tests for new business logic and API/state behavior.
- Never report a test as passed unless it was actually run.
- Do not hardcode access tokens, passwords, backend secrets, R2 credentials, sample production values or real user data.
- Keep secrets only on the backend. The mobile app may receive short-lived signed R2 URLs from the backend, but must not contain R2 credentials.
- Do not modify backend code or database migrations during Flutter-only phases unless the user explicitly authorizes it.
- Do not invent API endpoints, response fields, roles, statuses or business rules. Inspect backend code and its phase documentation first.
- Preserve backward compatibility with already completed frontend functionality.

---

## 3. Backend capability inventory reviewed from the supplied backend ZIP

The backend source and its included implementation documents were inspected. The backend documentation says it implements the capabilities below. Some phases were statically reviewed only; the documentation explicitly says that Maven tests/builds and migrations were not run for several phases. Therefore, API presence is not proof that the deployed database or server has been fully validated.

### Authentication and roles
- `POST /api/auth/login`
- `POST /api/auth/refresh`
- Roles: `SUPER_ADMIN`, `DISPATCHER`, `PLANT_COORDINATOR`, `SUPERVISOR`
- No backend logout/revocation endpoint is documented in the reviewed contract.
- Mobile logout should clear local credentials; do not invent a server logout endpoint.

### User administration â€” Super Admin
- `POST /api/users`
- `GET /api/users` with pagination/search/role/active filters
- `GET /api/users/{id}`
- `PUT /api/users/{id}`
- `PATCH /api/users/{id}/status`
- `PATCH /api/users/{id}/roles`
- `PATCH /api/users/{id}/password`

### Plants â€” Super Admin
- `POST /api/plants`
- `GET /api/plants` with pagination/search/active filters
- `GET /api/plants/{id}`
- `PUT /api/plants/{id}`
- `PATCH /api/plants/{id}/status`

### Products â€” Super Admin
- `POST /api/products`
- `GET /api/products` with pagination/search/active filters
- `GET /api/products/{id}`
- `PUT /api/products/{id}`
- `PATCH /api/products/{id}/status`
- Product unit enum: `TON`, `KILOGRAM`, `BAG`, `PIECE`.

### Production plans â€” Dispatcher and Super Admin
- `POST /api/production-plans`
- `GET /api/production-plans` with date/range/plant/product/status/pagination filters
- `GET /api/production-plans/{id}`
- `PUT /api/production-plans/{id}` â€” DRAFT only
- `PATCH /api/production-plans/{id}/publish`
- `PATCH /api/production-plans/{id}/cancel`
- Statuses documented: `DRAFT`, `PUBLISHED`, `CANCELLED`.
- A plan is one plant + one product + one production date.
- Published and cancelled plans are terminal. Published-plan cancellation is not supported.
- Plan targets are decimal tons and whole-number bags.

### Workers and workforce assignment â€” Plant Coordinator and Super Admin
- `POST /api/workers`
- `GET /api/workers` with search/active/pagination filters
- `GET /api/workers/{id}`
- `PUT /api/workers/{id}`
- `PATCH /api/workers/{id}/status`
- `POST /api/workforce-assignments`
- `POST /api/workforce-assignments/bulk`
- `GET /api/workforce-assignments` with date/range/plant/supervisor/worker/type/active filters
- `GET /api/workforce-assignments/{id}`
- `GET /api/workforce-assignments/plant/{plantId}?date=YYYY-MM-DD`
- `PATCH /api/workforce-assignments/{id}/remove`
- Workers are workforce records, not login accounts.
- One active Supervisor per plant/date; a Supervisor may supervise multiple Workers.
- Worker assignment is grouped under a responsible Supervisor for the same plant/date.
- Supervisor assignment removal also removes linked active Worker assignments for that plant/date.
- Date-specific assignment supports staffing/substitution by changing who is assigned on a given date, but no separate named â€œsubstitution workflowâ€ endpoint is documented.

### Supervisor daily reporting
- `GET /api/production-reports/plans?date=YYYY-MM-DD`
- `POST /api/production-reports`
- `GET /api/production-reports` with filters and pagination
- `GET /api/production-reports/{id}`
- Supervisor sees own reports and assigned published plans only.
- Super Admin can list/retrieve reports across Supervisors.
- Report submission uses `productionPlanId`, `actualTons`, `actualBags`, optional `remarks`.
- Planned values remain on the plan; actual values are stored separately.
- One report per production plan is enforced.
- Remarks are plain free text (backend validation documented as max 2000 chars); no language restriction is described.

### Production photos â€” Cloudflare R2
- `POST /api/production-reports/{reportId}/photos`
- `POST /api/production-reports/{reportId}/photos/{photoId}/complete`
- `GET /api/production-reports/{reportId}/photos`
- `GET /api/production-reports/{reportId}/photos/{photoId}/download-url`
- `DELETE /api/production-reports/{reportId}/photos/{photoId}`
- Supervisor uploads photos for own report; Super Admin can read/download/remove.
- Private R2 bucket; signed PUT/GET URLs; accepted JPEG/PNG/WebP; max 10 MiB per photo according to backend documentation.
- Client uploads directly to signed URL, then calls complete.
- Do not log or persist signed URLs longer than required.

### Review and approval â€” Super Admin
- `GET /api/production-report-reviews/pending?page=0&size=20`
- `GET /api/production-report-reviews/{reportId}`
- `POST /api/production-report-reviews/{reportId}/approve`
- `POST /api/production-report-reviews/{reportId}/reject` with a nonblank reason
- `POST /api/production-report-reviews/{reportId}/publish`
- `GET /api/production-report-reviews/{reportId}/history`
- Transitions: `SUBMITTED -> APPROVED` or `REJECTED`; `APPROVED -> PUBLISHED`.
- Rejected is terminal. No edit/resubmit or published reversal workflow is documented.
- Review detail includes report, photo metadata and history.

### Dashboard and analytics â€” Super Admin
- `GET /api/production-dashboard/kpis`
- `GET /api/production-dashboard/charts/planned-vs-actual-by-date`
- `GET /api/production-dashboard/charts/plant-wise`
- `GET /api/production-dashboard/charts/product-wise`
- `GET /api/production-dashboard/charts/achievement-by-plant`
- `GET /api/production-dashboard/charts/daily-trend`
- Optional filters: `startDate`, `endDate`, `plantId`, `productId`, `supervisorId`.
- KPI response fields documented in source:
  - `totalProductionPlans`
  - `totalPlannedTons`
  - `totalActualTons`
  - `totalPlannedBags`
  - `totalActualBags`
  - `achievementPercentage`
  - `reportsAwaitingReview`
  - `approvedReports`
  - `rejectedReports`
  - `publishedReports`
- Planned totals/counts are based on PUBLISHED plans. Actuals/achievement are based on PUBLISHED reports only.
- `GET /api/production-reporting/reports/export.csv` â€” exports filtered PUBLISHED reports.

---

## 4. Backend gaps and requirements that must not be faked in the UI

The reviewed backend documents/source do **not** establish the following capabilities:
- Configurable per-plant/per-product dynamic production form fields.
- Separate structured fields for cleaning, loading stock bags onto trucks, or no-production reasons.
- Production report edit/resubmit after submission or rejection.
- Dedicated supervisor substitution endpoint/workflow (date-based assignments exist, but business workflow details are not separately specified).
- Attendance capture or attendance approval.
- Incentive configuration/calculation, appraisal questionnaire, year-end scoring.
- In-app notifications / push notification API.
- Dashboard endpoints for live plant count, active workforce count or attendance summary (production dashboard KPIs are available).
- A documented API for a standalone report-photo gallery independent of report detail.
- A backend logout endpoint.

If these features are needed, show them as future/coming-soon or request a backend phase. Do not create fake buttons, hardcoded metrics or pretend that data is saved.

**Important business requirement from product discussions:** Some days a plant may have no production and may instead do cleaning or load existing stock bags onto trucks. Every report needs a free-text remarks field that accepts English, Kannada or other Unicode text and displays it exactly as submitted. The current report API supports optional free-text remarks, but structured cleaning/loading fields and configurable forms are not evidenced in this backend ZIP.

---

## 5. Recommended Flutter implementation phases

Each phase must be completed, tested, reviewed and committed before the next phase begins. Obtain explicit user approval before starting the next phase.

### Phase 0 â€” Repository baseline and durable project memory
**No product UI changes.**
**Current status: COMPLETE.** Repository baseline and durable project memory are documented. `flutter analyze` passes with no issues and all 15 tests pass. Authentication remains unchanged.
1. Inspect the actual Flutter repository, `AGENTS.md`, current Git status/diff, `pubspec.yaml`, router, theme, auth implementation and tests.
2. Compare the current Flutter state against this document.
3. Create/update:
   - `docs/PROJECT_STATUS.md` â€” completed features, current branch/commit, tests, known issues, next task.
   - `docs/IMPLEMENTATION_ROADMAP.md` â€” phases and completion status.
   - `docs/API_CONTRACT.md` â€” only verified backend routes, roles, parameters, payloads, statuses and known gaps.
   - `docs/DECISIONS.md` â€” architectural and business decisions; date and rationale.
4. Update `AGENTS.md` to require reading these documents at the start of every task and updating them at the end.
5. Do not rewrite working code. Ask before committing.
6. Do not mark Phase 0 complete until implementation is complete, `flutter analyze` passes, relevant tests pass, `PROJECT_STATUS.md` and this roadmap are updated, new decisions are recorded, and `API_CONTRACT.md` is updated if verified API details changed.

**Acceptance:** A new Codex session can read these files and correctly explain what is implemented, what is next, and what must not be changed.

### Phase 1 â€” Design system and authenticated app shell
**UI foundation, no new business APIs.**
- **Current status: COMPLETE.** Central design tokens, reusable UI components, responsive shared authenticated shell and role-specific temporary landing content are implemented. The four existing role routes and auth redirects are preserved. At Phase 1 completion, each role showed its functional Home destination; Phase 2 adds Plants navigation only for SUPER_ADMIN. `flutter analyze` passes and all 23 tests pass.
- Create reusable color, typography, spacing, radius, elevation and component tokens.
- Create reusable primary/secondary buttons, cards, status chips, form fields, loading/empty/error states and confirmation dialogs.
- Build authenticated navigation shell with role-aware menu destinations.
- Keep login and authentication behavior intact.
- Add responsive layout and consistent app bars/bottom navigation/drawer as appropriate.
- Use `material_ui` imports consistently with current project.
- Do not add dummy data as if it were live.

**Phase 1 acceptance:** Met. The app shell renders for all four roles, initially exposed each role Home destination, protected role routes, and preserved logout through the existing auth controller. Phase 2 adds only the approved Super Admin Plants destination.

### Phase 2 — Plant management (Super Admin)
**Current status: COMPLETE.** Plant directory, search, active/inactive filters, backend pagination, details, create/edit, and confirmed activation/deactivation are implemented using the existing API. `flutter analyze` and all automated tests pass. No backend or authentication files were changed.

Connect the verified `/api/plants` operations below. Show no physical delete action. Current app authorization uses the user's primary role; multi-role access and persistence across restoration are a Phase 3 requirement.

**Acceptance:** CRUD/status actions work against backend; paginated lists/search are correct; validation, loading, empty, error, and confirmation states are covered; only SUPER_ADMIN can access plant routes.

### Phase 3 — User and role management (Super Admin)
**Implementation status: DELIVERED; automated test verification pending.** Flutter code and documentation are updated, and `flutter analyze` passes. The user directed that no tests be added or run, so this phase is not marked complete under the project phase gate.
Screens:
- User list/search/filter by role and active state.
- User detail/create/edit.
- Role management.
- Activate/deactivate.
- Reset password with confirmation.
- Role-specific access and clear status.

Implemented using verified `/api/users` routes and DTOs. Do not add user-to-plant assignment or plant-scope enforcement in this phase.

**Acceptance:** User actions use backend data; last-active-admin and validation errors are displayed gracefully. Automated verification remains outstanding.

**Required authorization work:** Implemented. All login/refresh roles are saved in the secure session record and restored after restart. Authorization and navigation check role membership; Super Admin has priority when present anywhere in the set.

**Scope boundary:** General user-to-plant access assignment is not part of Phase 3. The previously recorded many-to-many authorization relationship remains a future architecture requirement; no access table/API or extra plant enforcement is added here. Date-wise Supervisor assignments remain a separate future Workforce Management concept.

### Phase 4 — Product management (Super Admin)
Screens:
- Product list/search/filter/status.
- Product details/create/edit and activate/deactivate.
- Form validation and duplicate-code error handling.

Connect `/api/products` after verifying its exact DTOs and query behavior against backend source.

**Acceptance:** Product operations use backend data; no physical delete action is shown.

### Phase 5 — Super Admin dashboard (real production analytics)
Connect:
- KPI endpoint.
- Planned-vs-actual/date trend.
- Plant-wise, product-wise, achievement-by-plant charts.
- Date, plant, product and supervisor filters.
- Pending report count from KPI.
- CSV export action.

Do not display fabricated counts or values. Plant and workforce list endpoints may support separately labeled counts but do not imply a dedicated dashboard KPI.

**Acceptance:** Loading, empty, error, refresh and filter states work; KPI/chart values are from backend; tap-through routes open implemented screens only.
### Phase 6 â€” Worker management (Plant Coordinator and Super Admin)
Screens:
- Worker directory with search/active filter.
- Create/edit worker.
- Worker details.
- Activate/deactivate worker.
- Pagination and validation.

Connect `/api/workers`.

**Acceptance:** Workers are clearly distinguished from application users; no login/password UI is provided for Workers.

### Phase 7 â€” Workforce planning and daily assignment
Screens:
- Select assignment date and plant.
- View current Supervisor and Worker groups.
- Assign Supervisor and Workers.
- Bulk assign one Supervisor group with selected Workers.
- Remove assignments with confirmation.
- View assignment history/filter by date, plant, Supervisor, Worker.
- Date-based Supervisor replacement flow, only to the extent supported by existing assignment APIs and uniqueness rules.

Connect `/api/workforce-assignments`.

**Backend constraints:** One active Supervisor per plant/date; one Supervisor can only be assigned to one plant per date; Worker assignment must belong to the same plant/date and responsible Supervisor. Removing a Supervisor removes linked active Worker assignments for that plant/date. Clearly warn before this cascading soft removal.

**Acceptance:** No conflicting assignments can be created; bulk assignment is treated as all-or-nothing; UI refreshes from server after changes.

### Phase 8 â€” Production planning (Dispatcher and Super Admin)
Screens:
- Plan list with date/range, plant, product and status filters.
- Create/edit draft plan.
- Plan details.
- Publish/cancel draft with confirmation.
- Status chips and plan summary.

Connect `/api/production-plans`.

**Backend constraints:** One plant/product/date tuple; active plant/product required; statuses DRAFT/PUBLISHED/CANCELLED; only DRAFT editable/cancellable/publishable; published and cancelled are terminal. Do not show cancellation for published plans.

**Acceptance:** Plans are persisted and reloaded from backend; conflicts and invalid transitions are shown clearly.

### Phase 9 â€” Supervisor home and production report creation
Screens:
- Supervisor dashboard/home.
- Assigned plant and current date context.
- Published plans for assigned plant/date.
- Plan selection and report form.
- Actual tons and whole bags.
- Multilingual free-text remarks.
- Photo selection/preview/remove-before-submit.
- Submit confirmation and success state.
- My reports list/detail/status.

Connect:
- `GET /api/production-reports/plans?date=...`
- `POST /api/production-reports`
- `GET /api/production-reports`
- `GET /api/production-reports/{id}`

**Important:** Report API is one submission per plan. Do not assume editing/resubmission is supported. Zero actuals are allowed; remarks should support cleaning/no-production explanations in free text. Structured cleaning/loading data is not supported by the reviewed backend contract.

**Acceptance:** Supervisor can only see their assigned published plans and own reports; validation and duplicate submission errors are handled.

### Phase 10 â€” Production photo upload and viewing
Implement R2 signed URL flow:
1. Request upload session from backend.
2. Upload bytes directly to signed URL with exact required headers.
3. Call complete endpoint.
4. Display READY photo metadata.
5. Fetch temporary download URL when viewing.
6. Soft-remove with confirmation.

**Security:** Never embed R2 credentials, log signed URLs or treat signed URLs as permanent. Support JPEG/PNG/WebP and backend size constraints. Handle expired upload URLs and failed completion.

**Acceptance:** Upload and download work on physical device/network; progress, retries and failure states are handled; photo access follows backend ownership rules.

### Phase 11 â€” Super Admin report review and approval
Screens:
- Pending review queue.
- Filterable report list.
- Report detail with planned vs actual quantities, remarks and photos.
- Review history timeline.
- Approve, reject with mandatory reason, publish.
- Status chips and confirmation dialogs.

Connect `/api/production-report-reviews` routes.

**Backend transitions:** SUBMITTED -> APPROVED or REJECTED; APPROVED -> PUBLISHED. Rejected is terminal. Only Super Admin may review/publish. No edit/resubmit or reverse-publish action.

**Acceptance:** State transitions and history are displayed exactly as backend returns them; duplicate/invalid transitions handled.

### Phase 12 â€” Analytics, report filters and CSV export
- Full analytics screen with trend, plant, product and achievement charts.
- Filter by date range, plant, product and Supervisor.
- Export filtered published reports as CSV.
- Use real endpoint definitions and KPI calculation semantics.
- Handle empty data and large responses.

**Acceptance:** Charts and exported filters agree with backend results; no client-side recalculation that contradicts backend definitions.

### Phase 13 â€” Cross-role polish, reliability and release readiness
- Verify role-based navigation for all four roles.
- Offline/network failure UX and retry strategy.
- Accessibility, font scaling, touch targets and device-size testing.
- Localization readiness and Unicode Kannada rendering.
- Photo upload reliability and memory usage.
- Session expiry, refresh and logout regression.
- End-to-end test matrix on Samsung phone.
- Release build configuration and HTTPS-only production API.
- Verify production DB migrations/backend deployment separately; do not run migrations from Flutter.

---

## 6. Role-to-screen map

| Role | Main mobile destinations |
|---|---|
| SUPER_ADMIN | Dashboard, Plants, Products, Users, Workers, Workforce, Production Plans, Report Review, Analytics |
| DISPATCHER | Production Plans |
| PLANT_COORDINATOR | Workers, Workforce Assignments |
| SUPERVISOR | Home/My Production, Assigned Plans, Create Report, My Reports, Profile |

Do not show inaccessible destinations. Enforce authorization in the UI for usability, but backend authorization remains authoritative.

---

## 7. Required Codex workflow for every phase

At the beginning of every new Codex task:
1. Read `AGENTS.md`.
2. Read `docs/PROJECT_STATUS.md`.
3. Read `docs/IMPLEMENTATION_ROADMAP.md`.
4. Read `docs/API_CONTRACT.md`.
5. Read `docs/DECISIONS.md`.
6. Inspect Git status and the relevant source files.
7. Confirm the current phase and exact scope before editing.

Before coding:
- State what is already implemented and what files will change.
- Verify endpoint contracts from backend source/docs or the API contract file.
- Identify dependencies and role restrictions.
- Ask about any unresolved business rule instead of guessing.

During implementation:
- Work only on the approved phase.
- Preserve existing working features.
- No placeholder buttons that appear functional.
- No fake live data.
- Keep UI, models, API clients, repositories/providers and screens separated consistently with the existing architecture.
- Add tests for parsing, repository/provider behavior, validation and important UI interactions.

At the end:
- Run `dart format` on changed files.
- Run `flutter analyze`.
- Run relevant `flutter test` tests.
- Report exact changed files, endpoints used, tests actually run and any limitations.
- Update `docs/PROJECT_STATUS.md`, `docs/IMPLEMENTATION_ROADMAP.md`, `docs/API_CONTRACT.md` (only if verified contracts changed), and `docs/DECISIONS.md`.
- Mark the phase complete only when acceptance criteria pass.
- Recommend a Git commit checkpoint.
- Do not begin the next phase without explicit user approval.

### Regression protection
Before and after every phase:
- Check `git status` and `git diff`.
- Run existing authentication tests.
- Never remove or weaken existing tests to make a phase pass.
- Do not overwrite user changes.
- Do not make broad refactors as part of a screen implementation.
- If a required backend capability is missing, stop and report it rather than simulating success.

---

## 8. Current next action

**Phases 0, 1, and 2 are complete. Phase 3 implementation is delivered; its automated test verification is pending under the user's instruction not to run tests. Phase 4 — Product Management — must not begin without explicit user approval.**

Plant management is implemented and validated. User management and multi-role session support are implemented; do not mark Phase 3 complete until its phase gate is satisfied. General user-to-plant assignments are not part of Phase 3.

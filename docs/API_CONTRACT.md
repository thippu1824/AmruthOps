# AmruthOps API Contract

**Reviewed:** 2026-12-04<br>
**Contract source:** Existing Flutter authentication plus reviewed Spring Boot source for the Phase 2 plant and Phase 3 user endpoints. Other backend capability inventory remains based on the supplied roadmap; do not infer unspecified DTOs.

The base URL currently configured in Flutter is `http://192.168.1.3:8080/api`; it is a local development setting, not a production contract.

## Authentication

| Method and path | Request | Response / behavior |
|---|---|---|
| `POST /api/auth/login` | `username`, `password` | `accessToken`, `refreshToken`, `tokenType`, `expiresIn`, `username`, `roles` |
| `POST /api/auth/refresh` | `refreshToken` | Same fields as login; refresh tokens rotate. |

Roles documented by the roadmap: `SUPER_ADMIN`, `DISPATCHER`, `PLANT_COORDINATOR`, `SUPERVISOR`. No backend logout/revocation endpoint is documented; mobile logout clears local credentials.

## Users, plants and products

| Capability | Documented operations | Documented filters / constraints |
|---|---|---|
| Users | `POST /api/users`; `GET /api/users`; `GET /api/users/{id}`; `PUT /api/users/{id}`; `PATCH /api/users/{id}/status`; `PATCH /api/users/{id}/roles`; `PATCH /api/users/{id}/password` | All require `SUPER_ADMIN`. List query: `page` (0 default, min 0), `size` (20 default, 1–100), `search` (case-insensitive username/displayName), optional `role`, optional `active`, `sortBy` default `username` (allowlist `id`, `username`, `displayName`, `active`, `createdAt`, `updatedAt`), `direction` `ASC` default or `DESC`. |
| Plants | `POST /api/plants`; `GET /api/plants`; `GET /api/plants/{id}`; `PUT /api/plants/{id}`; `PATCH /api/plants/{id}/status` | SUPER_ADMIN. List: `page` default 0; `size` default 20, max 100; `search` is a case-insensitive substring of name/code; optional `active`; `sortBy` allowlist `id`, `plantCode`, `plantName`, `active`, `createdAt`, `updatedAt` (default `plantName`); `direction` default `ASC`. |
| Products | `POST /api/products`; `GET /api/products`; `GET /api/products/{id}`; `PUT /api/products/{id}`; `PATCH /api/products/{id}/status` | List supports pagination, search and active filters. Units: `TON`, `KILOGRAM`, `BAG`, `PIECE`. |

Plant create/update request fields: required `plantCode` (1–30 letters, digits, dots, underscores or hyphens; case-insensitive uniqueness), required `plantName` (max 100), optional `description` (max 1,000). Response fields: `id`, `plantCode`, `plantName`, `description`, `active`, `createdAt`, `updatedAt`. List returns `content`, `page`, `size`, `totalElements`, `totalPages`, `first`, and `last`. Create returns HTTP 201 with `PlantResponse` and a `Location` header; list/get/update/status return HTTP 200, with plant writes returning the DTO. Status request is `{ "active": true }` or `{ "active": false }`. Standard errors use `timestamp`, `status`, `code`, `message`, `fieldErrors`, and `path`; relevant statuses include 400 validation, 401 unauthenticated, 403 forbidden, 404 missing plant, and 409 duplicate plant code.

User API details verified from backend source:

- `POST /api/users` accepts `{username, displayName, password, roles, active?}` and returns HTTP 201 with `UserResponse` plus `Location`. `active` defaults to true. Username is required, 3–50 characters, matching `^[A-Za-z0-9][A-Za-z0-9._-]{2,49}$`; backend trims and lowercases it and enforces case-insensitive uniqueness. `displayName` is required, max 100 characters. Password is 12–72 characters and at most 72 UTF-8 bytes. `roles` is a nonempty set of supported role names.
- `GET /api/users` returns `{content, page, size, totalElements, totalPages, first, last}`. Each content entry is a `UserResponse`.
- `GET /api/users/{id}` returns `UserResponse`.
- `PUT /api/users/{id}` accepts `{displayName}` and returns `UserResponse`.
- `PATCH /api/users/{id}/status` accepts `{active: boolean}` and returns `UserResponse`. Deactivation revokes active refresh tokens; backend prevents disabling the last active Super Admin.
- `PATCH /api/users/{id}/roles` accepts `{roles: [roleName, ...]}` and returns `UserResponse`. At least one role is required; backend prevents removal of `SUPER_ADMIN` from the last active Super Admin.
- `PATCH /api/users/{id}/password` accepts `{password}` with the same password constraints, revokes active refresh tokens, and returns HTTP 204 without a body.
- `UserResponse` fields: `id`, `username`, `displayName`, `roles`, `active`, `createdAt`, `updatedAt`.

Standard errors use `timestamp`, `status`, `code`, `message`, `fieldErrors`, and `path`. User management request/response behavior is implemented only in Flutter; no backend code was changed for Phase 3.

Plant request/response DTO schemas beyond the fields explicitly listed below must still be checked against backend source before implementation.

## Production plans

Documented for Dispatcher and Super Admin:

- `POST /api/production-plans`
- `GET /api/production-plans` with date/range, plant, product, status and pagination filters
- `GET /api/production-plans/{id}`
- `PUT /api/production-plans/{id}` — DRAFT only
- `PATCH /api/production-plans/{id}/publish`
- `PATCH /api/production-plans/{id}/cancel`

Statuses are `DRAFT`, `PUBLISHED`, `CANCELLED`. A plan represents one plant, one product and one production date. Targets are decimal tons and whole-number bags. Published and cancelled plans are terminal; published-plan cancellation is not supported. Exact JSON field names are not supplied.

## Workers and workforce assignments

Documented for Plant Coordinator and Super Admin:

- Workers: `POST /api/workers`; `GET /api/workers` (search, active and pagination filters); `GET /api/workers/{id}`; `PUT /api/workers/{id}`; `PATCH /api/workers/{id}/status`.
- Assignments: `POST /api/workforce-assignments`; `POST /api/workforce-assignments/bulk`; `GET /api/workforce-assignments` (date/range, plant, supervisor, worker, type, active and pagination filters); `GET /api/workforce-assignments/{id}`; `GET /api/workforce-assignments/plant/{plantId}?date=YYYY-MM-DD`; `PATCH /api/workforce-assignments/{id}/remove`.

Workers are not login accounts. One active Supervisor is allowed per plant/date; a Supervisor may supervise multiple Workers. A Worker assignment is grouped under a responsible Supervisor for the same plant/date. Removing a Supervisor assignment also removes linked active Worker assignments for that plant/date. No separate named substitution endpoint is documented.

## Production reports and photos

Documented report operations:

- `GET /api/production-reports/plans?date=YYYY-MM-DD`
- `POST /api/production-reports` with `productionPlanId`, `actualTons`, `actualBags`, and optional `remarks`
- `GET /api/production-reports` with filters and pagination
- `GET /api/production-reports/{id}`

One report per production plan is enforced. Planned values remain on the plan; actuals are stored separately. Supervisors see their own reports and assigned published plans; Super Admin can list/retrieve reports across Supervisors. Remarks are free text, documented with a 2000-character maximum; Unicode/language restrictions are not documented.

Documented photo operations:

- `POST /api/production-reports/{reportId}/photos`
- `POST /api/production-reports/{reportId}/photos/{photoId}/complete`
- `GET /api/production-reports/{reportId}/photos`
- `GET /api/production-reports/{reportId}/photos/{photoId}/download-url`
- `DELETE /api/production-reports/{reportId}/photos/{photoId}`

The supplied roadmap describes a private R2 bucket, signed PUT/GET URLs, JPEG/PNG/WebP, and a 10 MiB per-photo maximum. Uploads go directly to the signed URL, followed by the complete call. Exact headers and JSON DTO schemas are not included here and must be verified before implementing upload code. Signed URLs must not be logged or retained longer than needed.

## Review, dashboard and exports

Review operations documented for Super Admin:

- `GET /api/production-report-reviews/pending?page=0&size=20`
- `GET /api/production-report-reviews/{reportId}`
- `POST /api/production-report-reviews/{reportId}/approve`
- `POST /api/production-report-reviews/{reportId}/reject` with a nonblank reason
- `POST /api/production-report-reviews/{reportId}/publish`
- `GET /api/production-report-reviews/{reportId}/history`

Transitions: `SUBMITTED` to `APPROVED` or `REJECTED`; `APPROVED` to `PUBLISHED`. Rejected is terminal; no edit/resubmit or published reversal is documented.

Super Admin analytics routes:

- `GET /api/production-dashboard/kpis`
- `GET /api/production-dashboard/charts/planned-vs-actual-by-date`
- `GET /api/production-dashboard/charts/plant-wise`
- `GET /api/production-dashboard/charts/product-wise`
- `GET /api/production-dashboard/charts/achievement-by-plant`
- `GET /api/production-dashboard/charts/daily-trend`
- `GET /api/production-reporting/reports/export.csv`

Chart filters may include `startDate`, `endDate`, `plantId`, `productId`, and `supervisorId`. KPI fields documented in the roadmap: `totalProductionPlans`, `totalPlannedTons`, `totalActualTons`, `totalPlannedBags`, `totalActualBags`, `achievementPercentage`, `reportsAwaitingReview`, `approvedReports`, `rejectedReports`, and `publishedReports`. Planned totals are based on published plans; actuals and achievement are based on published reports. CSV export covers filtered published reports.

## Documented backend gaps

No API is documented for a backend logout, structured cleaning/loading fields, configurable report fields, attendance, incentives/appraisals, notifications, report editing/resubmission, standalone photo gallery, or dedicated substitution workflow. Do not present these as implemented or invent routes. The roadmap is the authority for this inventory until backend source is available for verification.

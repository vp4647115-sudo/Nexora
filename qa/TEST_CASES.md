# NEXORA ERP — Test Cases (`TEST_CASES.md`)

| ID | Category | Test Case | Expected Result | Status |
|---|---|---|---|---|
| TC-01 | Unit | `AcademicCatalog.limits` sum equals 30 marks across 10 questions | Total = 30 | PASS |
| TC-02 | Unit | `AcademicCatalog.subjectsFor` resolves Diploma & Engineering subjects | Exact subject list returned | PASS |
| TC-03 | Unit | `WorkspaceState` computes attendance % and pending assignments | Accurate % and filtered tasks | PASS |
| TC-04 | API | `NexoraApiClient.postAction('login')` extracts & stores `nxsession` | Token persisted in secure storage | PASS |
| TC-05 | API | `NexoraApiClient.fetchWorkspace` throws `NexoraApiException` on 401/403 | Exception thrown | PASS |
| TC-06 | Security | Unauthenticated request to `/api/v1/admin/registrations` | HTTP 401 Unauthorized | PASS |
| TC-07 | Security | Student attempts `/api/v1/admin/registrations` or `/marks/publish` | HTTP 403 Forbidden | PASS |
| TC-08 | Security | Student reads `/api/v1/marks/results` | Only own `PUBLISHED` rows returned | PASS |
| TC-09 | Validation | Teacher submits out-of-range marks (`Q1=99`) or extra `teacher_id` field | HTTP 400 Bad Request | PASS |
| TC-10 | Security | Teacher without `can_notify_all_students` sends `INSTITUTION` push | HTTP 403 Forbidden | PASS |
| TC-11 | Payment | Forged `x-razorpay-signature` on `/api/v1/payments/webhook` | HTTP 403 Forbidden | PASS |
| TC-12 | Payment | Valid HMAC-SHA256 signature on `/api/v1/payments/webhook` | HTTP 201 `{ received: true }` | PASS |
| TC-13 | Offline | Offline queue rejects `payments`, `review`, `createStaff`, `plans` | `NexoraApiException` thrown | PASS |
| TC-14 | Offline | Offline queue stores `draft` attendance and flushes on reconnect | Synced = 1, queue cleared | PASS |
| TC-15 | Security | File upload > 25 MB rejected client-side before network transfer | `NexoraApiException` thrown | PASS |
| TC-16 | UI/UX | Student, Teacher, Admin dashboards render on 360x640 phone | Zero layout overflow | PASS |
| TC-17 | UI/UX | `LoginScreen`, `CredentialsCard`, `PaperBreakdown`, `TimetableView`, `CoursesView`, `AnalyticsAndReportsView` | Render cleanly with Material ink | PASS |
| TC-18 | Load | 150 concurrent requests to `/api/v1/extensions/assistant/attendance-projection` | 100% HTTP 201, p95 < 100ms | PASS |

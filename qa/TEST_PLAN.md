# NEXORA ERP — Master Test Plan (`TEST_PLAN.md`)

## 1. Scope & Objectives
Validate the standalone native Android Flutter application (`com.nexora.erp`) and the NestJS `/api/v1` backend across functional, security, integration, performance, offline synchronization, accessibility, and release readiness criteria before production rollout.

## 2. Systems Under Test
- **Frontend**: `nexora_erp_android` (Flutter 3.50.3 / Dart 3.14.3, Riverpod, GoRouter, Dio, SQLite, FlutterSecureStorage)
- **Backend**: `backend` (NestJS 10, TypeScript 5.7, Supabase PostgreSQL + RLS, Firebase Admin & FCM, Google Sheets & Drive, Razorpay, Redis + BullMQ)

## 3. Test Levels & Strategy
| Test Type | Tooling | Execution Status |
|---|---|---|
| Unit & Widget Tests | `flutter test`, `jest` | Executed & Passed |
| API, RBAC & Validation Tests | `supertest` + NestJS `Test` | Executed & Passed |
| Load & Concurrency Benchmark | `supertest` concurrent runner | Executed (150 concurrent reqs) |
| Static Analysis | `flutter analyze`, `tsc --noEmit` | Executed & Passed (0 errors) |
| External Tools (`k6`, `JMeter`, `Appium`, `MobSF`, `OWASP ZAP`, `SonarQube`, `Firebase Test Lab`) | Not installed locally | Deferred to CI / Staging |
| Live E2E (Firebase, Supabase, Sheets, Drive, Razorpay Test Mode) | Live credentials required | Pending Staging Env |

## 4. Release Gate Criteria
1. Zero open **Critical** or **High** defects.
2. 100% pass rate on automated unit, API security, and regression suites.
3. Server-side signature & webhook verification enforced for all Razorpay payments.
4. Authorized stakeholder UAT sign-off completed.

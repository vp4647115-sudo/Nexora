# NEXORA ERP — Mobile API & Backend Integration

## 1. Endpoint & Authentication
The Android app communicates with the NEXORA `/api/data` endpoint over HTTPS using `Dio`:
- **Session Persistence**: `POST /api/data` (`login` / `change`) issues an `nxsession` 64-char hex token. `NexoraApiClient` extracts the token from `Set-Cookie` and sends both `Cookie: nxsession=<token>` and `Authorization: Bearer <token>` on subsequent requests.
- **Mobile Gateway (`backend/mobile_gateway_worker.ts`)**: Because the original private Sites deployment relies on the `oai-authenticated-user-id` gateway header, `mobile_gateway_worker.ts` provides a deployable Cloudflare Worker adapter that injects `WORKSPACE_OWNER_ID` server-side and normalizes `Authorization: Bearer <token>` into `nxsession` cookies.

## 2. API Operations
### GET `/api/data`
Returns the role-scoped workspace payload (`role`, `den`, `root`, `scope`, `profile*`, `directory`, `reports`, `roll`, `draft`, `scores`, `grades`, `tasks`, `work`, `notes`, `notices`, `broadcast`, `tests`, `years`, `departments`, `plans`, `splits`, `payments`, `examFee`, `minimum`, `events`, `targets`, `driveFolder`, `driveReady`, `pendingCloud`).

### POST `/api/data` (`{ "k": "<action>", "v": <payload> }`)
- **Auth & Onboarding**: `otpSend`, `otpCheck`, `register`, `recover`, `login`, `change`, `logout`
- **Student**: `work`, `payments`, `splits`, `profileStudent`, `prefsStudent`, `feedback`
- **Teacher**: `years`, `roll`, `draft`, `tasks`, `notes`, `notices`, `tests`, `scores`, `profileTeacher`, `prefsTeacher`, `feedback`
- **Admin**: `createStaff`, `addStudent`, `review`, `disable`, `reissue`, `broadcast`, `departments`, `years`, `plans`, `examFee`, `minimum`, `profileAdmin`, `prefsAdmin`

### Media & Google Drive
- `POST /api/data?upload=1&name=<filename>&audience=<private|class|department>` with `x-nexora-upload: 1` (max 25 MB).
- `GET /api/data?file=<uuid>` streams authorized attachments with range support.
- All Google OAuth client secrets and refresh tokens remain exclusively on the server.

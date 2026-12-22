# REST API Specification (`API.md`)

Base Prefix: `/api/v1` | Swagger UI: `/api/docs`

- `POST /auth/resolve-identifier` — Resolve DEN ID / SIP ID / Admin ID / username to Firebase email
- `GET /auth/me` — Authenticated user profile & role metadata
- `POST /auth/device` — Register Android FCM token
- `POST /auth/logout` — Revoke Firebase refresh tokens
- `POST /registration/email-otp/send` & `verify` & `submit` — 2-factor phone+email verified registration
- `GET /students/dashboard`, `GET /teachers/classes`, `GET /teachers/directory`
- `GET /admin/registrations`, `POST /admin/registrations/:id/review`, `POST /admin/users/:id/suspend`, `GET /admin/audit-logs`
- `POST /attendance/submit`, `GET /attendance/summary`, `GET /attendance/export`
- `POST /marks/publish`, `GET /marks/results`
- `GET /assignments`, `POST /assignments`, `POST /assignments/:id/submit`, `POST /assignments/submissions/:id/evaluate`
- `GET /timetable`, `GET /examinations`, `POST /examinations`
- `POST /resources/upload`, `GET /resources/:id/download`, `PATCH /resources/:id/rename`, `DELETE /resources/:id`, `GET /resources/search`
- `POST /notifications/send`, `GET /notifications`, `POST /notifications/:id/read`
- `POST /payments/orders`, `POST /payments/verify`, `POST /payments/webhook`, `GET /payments/history`
- `GET /extensions/*` — Library, Chat, Hostel, Transport, Guardian, Attendance Projection

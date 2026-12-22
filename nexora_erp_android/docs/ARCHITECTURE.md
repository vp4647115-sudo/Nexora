# NEXORA ERP — Android Application Architecture

## 1. Overview
NEXORA ERP is a standalone native Android application built with Flutter and Dart (`com.nexora.erp`, minSdk 26 / Android 8.0+). It replicates the existing NEXORA College ERP web application using native Flutter widgets, without any WebView, HTML, CSS, or JavaScript runtime.

## 2. Feature-First Clean Architecture
```text
lib/
├── core/
│   ├── config/app_config.dart             # --dart-define=NEXORA_API_URL config & limits
│   ├── constants/academic_catalog.dart    # Exact port of app/academic.ts
│   ├── network/nexora_api_client.dart     # Dio client, nxsession cookie + Bearer auth, Drive upload/download
│   ├── services/native_services.dart      # Android Notification Channels, TTS, Haptics, Share Sheet
│   ├── storage/
│   │   ├── offline_database.dart          # SQLite (sqflite) workspace cache & sync_queue
│   │   └── secure_session_storage.dart    # Android Keystore-backed FlutterSecureStorage
│   ├── theme/nexora_theme.dart            # ThemeData, NexoraColors ThemeExtension, Inter font
│   └── widgets/
│       ├── nexora_logo.dart               # Original N mark, campus.svg + paper plane, hills.svg
│       └── nexora_components.dart         # Reusable cards, sparkline stats, badges, row tiles
└── features/
    ├── admin/presentation/                # Directory, Verification, Departments, Courses, Years, Feedback, Reports
    ├── assignments/presentation/          # Assignments, Submissions, Evaluation, Results & 10-Q Marks Grid
    ├── attendance/presentation/           # Student subject calendar & Teacher mark/draft/submit
    ├── auth/presentation/                 # Login, ForcePassword, 4-step Onboard + OTP, CredentialsCard
    ├── dashboard/presentation/            # Student, Teacher & Admin Home dashboards + Year Attendance Chart
    ├── fees/presentation/                 # Student Balance/Splits/Demo Pay/Receipt & Admin Fee Ledger/Plans
    ├── notices/presentation/              # Bulletins, Department Broadcasts & 25 MB Drive Attachments
    ├── profile/presentation/              # Profile view/edit, Photo upload, Settings, Global Search
    ├── resources/presentation/            # Study Materials (Units 1-4) & Tests with TTS Listen
    ├── timetable/presentation/            # Weekly schedule & Academic Calendar
    └── workspace/
        ├── data/workspace_repository.dart # Coordinates API + SQLite cache + offline sync queue
        ├── domain/workspace_state.dart    # Immutable state & role/academic computations
        └── presentation/                  # Riverpod WorkspaceController & WorkspaceShell
```

## 3. State Management & Navigation
- **Riverpod**: `workspaceProvider` (`StateNotifierProvider`) manages authenticated state, connectivity status, offline cache fallback, and pending sync queue flushing.
- **GoRouter**: Handles top-level routing (`LoginScreen`, `ForcePasswordScreen`, `WorkspaceShell`), while Android system back navigation is handled via `PopScope` inside `WorkspaceShell`.

## 4. Offline-First & Security
- **Secure Storage**: Session tokens (`nxsession`) and remembered student `DEN ID` are stored in `FlutterSecureStorage` (EncryptedSharedPreferences). Plaintext passwords are never persisted.
- **SQLite Cache & Sync Queue**: Authorized workspace snapshots are cached in `workspace_cache`. Eligible offline edits (`draft`, `grades`, `prefs*`) are queued in `sync_queue` with unique `op_key` deduplication and flushed automatically when connectivity returns.
- **Privileged Actions**: Admin actions (approvals, staff creation, password resets, fee plans) require live server verification.

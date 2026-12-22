# NEXORA ERP — Native Android Application

Standalone native Android application (`com.nexora.erp`) converted from the NEXORA College ERP web application using Flutter, Dart, Riverpod, GoRouter, Dio, and SQLite.

## Prerequisites
- Flutter SDK `3.50.3+` (Dart `3.14.3+`)
- Android SDK (API 26+ / Android 8.0+)
- Java 17+

## Configuration
1. Copy `.env.example` for reference.
2. Pass your deployed API / Mobile Gateway URL at build time:
   ```bash
   flutter run --dart-define=NEXORA_API_URL=https://your-gateway.example.com
   ```
   You can also configure the server URL from the Login screen -> top-right menu -> Settings icon.

## Commands
```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
flutter build appbundle --release
```

## Release Signing
Before publishing to Google Play, configure `android/key.properties` and update `signingConfigs` in `android/app/build.gradle.kts` to use your release keystore instead of the debug signing config.
